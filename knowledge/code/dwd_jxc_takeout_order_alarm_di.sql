--odps sql 
--********************************************************************--
--创建时间:2026-05-14 17:53:04
--创建者:童尧-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 外卖订单库存扣减异常监控报警
-- 核心口径：
-- 1. 云徙销售明细先聚合成“应扣减结果”，同一订单内套餐菜和单品菜出现相同 dish_unicode 时数量合并。
-- 2. 海豹扣减流水是物料维度，需先折叠物料行，再生成“实际扣减结果”，避免一个 dish_unicode 对应多个 material_code 时重复计数。
-- 3. dish_code 与 dish_unicode 是一对多关系，规格级对账只使用 dish_unicode，避免把同菜品下不同规格误匹配。
-- 4. 判定顺序：三方编码未映射 -> 整单未扣减 -> 部分子商品未扣减 -> 数量异常 -> 扣减编码异常。

-- 云徙外卖订单
WITH biz_order AS (
    SELECT 
        trade_no  -- 订单编号
        ,status
        ,new_status
        ,order_type
        ,place_time  -- 订单时间
        -- ,end_time    -- 三方平台完成时间
    FROM udi.src_yx_dwd_biz_order_di
    WHERE ds = '${bizdate}'
        AND dt = '${yesterday}'
        AND new_status IN ('SUCCESS')
),

-- 云徙系统的菜品销售明细
sale_detail AS (
    SELECT 
        trade_no,
        order_status,
        sale_date,
        shop_code AS yx_shop_code,    -- 云徙门店编码
        shop_name AS yx_shop_name,    -- 云徙门店名称
        parent_shop_code,  -- 云徙父门店编码
        parent_shop_name,  -- 云徙父门店名称
        ipms_item_code AS dish_code,     -- 菜品编码
        ipms_sku_code AS dish_unicode,   -- 菜品子编码
        item_name,         -- 菜品名称
        sale_type,         -- 菜品售卖类型（分为：套餐售卖，独立售卖）
        -- item_type_name,    -- 商品类型名称（分为：单品，套餐。注意：这里面的单品包含套餐和套餐外的单品。套餐只是套餐名称，没有对应的菜品子编码）
        parent_item_code,  -- 套餐编码
        parent_item_name,  -- 套餐名称
        CAST(quantity AS DECIMAL(18, 4)) AS quantity,          -- 售卖数量
        tenant_id,         -- 租户ID
        product_line,      -- 业务线
        order_channel_name,  -- 平台名称
        order_code         -- 渠道订单号
    FROM udi.src_yx_ads_mcht_item_sale_detail_di
    WHERE ds = '${bizdate}'
        AND dt = '${yesterday}'
        AND order_status IN ('SUCCESS')
        AND ipms_sku_code IS NOT NULL 
        AND item_type_name IN ('单品')
),

-- 云徙门店编码
store_info_yx AS (
    SELECT 
        yx_shop_code,   -- 云徙的门店编码
        yx_shop_name,   -- 云徙的门店名称
        store_code,     -- 内部的门店编码（一个store_code可能对应多个yx_shop_code）
        store_name      -- 内部的门店名称
    FROM uds.ads_pub_store_send_basic_info_df
    WHERE ds=MAX_PT('uds.ads_pub_store_send_basic_info_df')
        AND store_code IS NOT NULL
        AND store_code <> ''
        AND store_name IS NOT NULL
        AND store_name <> ''
),

-- 合并门店数据的云徙销售明细
sale_detail_yx AS ( 
    SELECT 
        a.trade_no,
        a.order_status,
        a.sale_date,
        a.yx_shop_code,
        a.yx_shop_name,
        a.parent_shop_code,
        a.parent_shop_name,
        a.dish_code,
        a.dish_unicode,
        a.item_name,
        a.sale_type,
        a.parent_item_code,
        a.parent_item_name,
        a.quantity,
        a.tenant_id,
        a.product_line,
        a.order_channel_name,
        a.order_code,
        b.store_code,
        b.store_name
    FROM sale_detail a
    LEFT JOIN store_info_yx b
        ON a.yx_shop_code = b.yx_shop_code
),

-- 海豹系统的外卖数据，并且对菜品信息进行解析
seal_system AS (
    SELECT
        t.extend_item_id AS trade_no,  -- 订单编号
        t.shop_code AS store_code,
        t.shop_name AS store_name,
        t.material_code,
        t.platform,                    -- 平台名称
        t.create_time,                 -- 海豹扣减时间
        CAST(t.dish_num AS DECIMAL(18, 4)) AS dish_num,   -- 扣减数量

        CASE
            WHEN dish_info IS NOT NULL 
                AND INSTR(dish_info, '-(') > 0
            THEN SPLIT_PART(SPLIT_PART(dish_info, '-(', 2), ',', 1)
            ELSE NULL
        END AS dish_code,
        CASE
            WHEN dish_info IS NOT NULL 
                AND INSTR(dish_info, '-(') > 0
            THEN SPLIT_PART(SPLIT_PART(SPLIT_PART(dish_info, '-(', 2), ',', 2), ')', 1)
            ELSE NULL
        END AS dish_unicode
    FROM udi.ods_chain_scm_material_change_record_df t
    INNER JOIN biz_order b
        ON t.extend_item_id = b.trade_no
    WHERE t.ds = '${bizdate}'
),


-- 应扣减结果：按订单 + 门店 + 平台 + 子商品编码聚合
-- 这里会合并同一订单内“套餐里的菜”和“单品菜”产生的相同 dish_unicode。
deduct_yx AS (
    SELECT
        a.trade_no,
        MAX(b.place_time) AS place_time,
        a.store_code,
        a.store_name,
        a.yx_shop_code,
        a.yx_shop_name,
        a.order_channel_name AS platform,
        a.product_line,
        a.tenant_id,
        a.order_code,
        MAX(
            CASE
                WHEN a.parent_item_name IS NOT NULL AND TRIM(a.parent_item_name) <> '' THEN a.parent_item_name
                ELSE a.item_name
            END
        ) AS package_name,   -- 优先使用套餐名称 parent_item_name；如果没有套餐名称，则使用当前商品名称 item_name；
        MAX(a.item_name) AS sub_item_name,
        a.dish_code AS expect_dish_code,
        a.dish_unicode AS expect_dish_unicode,
        SUM(NVL(a.quantity, CAST(0 AS DECIMAL(18, 4)))) AS expect_deduct_qty
    FROM sale_detail_yx a
    INNER JOIN biz_order b
        ON a.trade_no = b.trade_no
    GROUP BY
        a.trade_no,
        a.store_code,
        a.store_name,
        a.yx_shop_code,
        a.yx_shop_name,
        a.order_channel_name,
        a.product_line,
        a.tenant_id,
        a.order_code,
        a.dish_code,
        a.dish_unicode
),



-- 海豹物料维度明细先按订单 + 子商品编码 + 物料编码聚合
-- 同一 material_code 如果因为多次扣减产生多条流水，先在这里合并。
seal_material_deduct AS (
    SELECT
        trade_no,
        MAX(store_code) AS store_code,
        MAX(store_name) AS store_name,
        MAX(platform) AS platform,
        material_code,
        dish_code,
        dish_unicode,
        SUM(NVL(dish_num, CAST(0 AS DECIMAL(18, 4)))) AS material_dish_num,
        MIN(create_time) AS first_deduct_time,
        MAX(create_time) AS last_deduct_time,
        COUNT(1) AS material_record_cnt
    FROM seal_system
    WHERE dish_unicode IS NOT NULL
        AND TRIM(dish_unicode) <> ''
    GROUP BY
        trade_no,
        material_code,
        dish_code,
        dish_unicode
),


-- 实际扣减结果：按订单 + 子商品编码聚合
-- 注意：海豹是物料维度，一个 dish_unicode 可能拆出多个 material_code。
-- dish_num 是菜品规格数量，会在每个物料行重复出现，所以这里取 MAX(material_dish_num)，不能 SUM(material_dish_num)。

-- 现在这么做似乎还有问题，如果遇到一个dish_unicode下面，多个material_code，但是这些material_code里面有重复的（2026051111350704082370237）
deduct_system AS (
    SELECT
        trade_no,
        MAX(store_code) AS store_code,
        MAX(store_name) AS store_name,
        MAX(platform) AS platform,
        MAX(material_code) AS actual_material_code,
        dish_code AS actual_dish_code,
        dish_unicode AS actual_dish_unicode,
        MAX(material_dish_num) AS actual_deduct_qty,
        MIN(first_deduct_time) AS first_deduct_time,
        MAX(last_deduct_time) AS last_deduct_time,
        SUM(material_record_cnt) AS actual_record_cnt,
        COUNT(DISTINCT material_code) AS actual_material_cnt
    FROM seal_material_deduct
    GROUP BY
        trade_no,
        dish_code,
        dish_unicode
),


-- 订单级实际扣减汇总，用于判断整单未扣减
order_actual AS (
    SELECT
        trade_no,
        MAX(store_code) AS actual_store_code,
        MAX(store_name) AS actual_store_name,
        MAX(platform) AS actual_platform,
        SUM(actual_deduct_qty) AS order_actual_deduct_qty,
        MIN(first_deduct_time) AS first_deduct_time,
        MAX(last_deduct_time) AS last_deduct_time,
        COUNT(1) AS actual_sku_cnt
    FROM deduct_system
    GROUP BY trade_no
),

-- 订单数量
valid_order_stat AS (
    SELECT
        COUNT(DISTINCT trade_no) AS order_total_cnt,
        1 AS key
    FROM deduct_yx
),


-- 以“应扣减结果”为主输出异常
expected_alarm AS (
    SELECT
        e.store_code,
        NVL(e.store_name, oa.actual_store_name) AS store_name,
        e.yx_shop_code,
        e.yx_shop_name,
        e.trade_no,
        NVL(e.platform, oa.actual_platform) AS platform,
        e.product_line,
        e.tenant_id,
        e.order_code,
        e.package_name,
        e.sub_item_name,
        e.expect_dish_code,
        e.expect_dish_unicode,
        a.actual_dish_code,
        a.actual_dish_unicode,
        a.actual_material_code,

        e.place_time,
        a.first_deduct_time,
        a.last_deduct_time,

        e.expect_deduct_qty,
        CASE
            WHEN a.actual_deduct_qty IS NOT NULL THEN a.actual_deduct_qty
            ELSE CAST(0 AS DECIMAL(18, 4))
        END AS actual_deduct_qty,
        CASE
            -- 云徙侧没有 dish_unicode -> 三方编码未映射
            WHEN e.expect_dish_unicode IS NULL OR TRIM(e.expect_dish_unicode) = '' THEN '三方编码未映射'  

            -- 这个订单在海豹完全没有扣减 -> 整单未扣减
            WHEN oa.trade_no IS NULL THEN '整单未扣减'

            -- -- 按 dish_unicode 找不到，但按 dish_code 能找到 -> 说明可能扣到了别的子编码
            -- WHEN a.trade_no IS NULL AND dc.trade_no IS NOT NULL THEN '扣减编码异常'  

            -- 按 dish_unicode 找不到，按 dish_code 也找不到 -> 部分子商品未扣减
            WHEN a.trade_no IS NULL THEN '部分子商品未扣减'  

            -- 编码找到了，但数量不一致 -> 数量异常
            WHEN e.expect_deduct_qty <> a.actual_deduct_qty THEN '数量异常' 
            
            -- dish_unicode 一样，但 dish_code 不一样 -> 扣减编码异常
            WHEN a.actual_dish_code IS NOT NULL
                AND e.expect_dish_code IS NOT NULL
                AND a.actual_dish_code <> e.expect_dish_code THEN '扣减编码异常' 
            ELSE NULL
        END AS exception_type,
        GETDATE() AS alarm_time,
        CAST(NULL AS STRING) AS brand
    FROM deduct_yx e
    LEFT JOIN deduct_system a
        ON e.trade_no = a.trade_no
        AND e.expect_dish_unicode = a.actual_dish_unicode
    LEFT JOIN order_actual oa
        ON e.trade_no = oa.trade_no
),


alarm_detail AS (
    SELECT
        store_code,
        store_name,
        yx_shop_code,
        yx_shop_name,
        trade_no,
        platform,
        product_line,
        tenant_id,
        order_code,
        package_name,
        sub_item_name,
        expect_dish_code,
        expect_dish_unicode,
        actual_dish_code,
        actual_dish_unicode,
        actual_material_code,
        place_time,
        first_deduct_time,
        last_deduct_time,
        expect_deduct_qty,
        actual_deduct_qty,
        exception_type,
        alarm_time,
        brand,
        1 AS key
    FROM expected_alarm
    WHERE exception_type IS NOT NULL
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_takeout_order_alarm_di PARTITION (ds = '${today}')
SELECT
    d.store_code,
    d.store_name,
    d.yx_shop_code,
    d.yx_shop_name,
    d.trade_no,
    d.platform,
    d.product_line,
    d.tenant_id,
    d.order_code,
    d.package_name,
    d.sub_item_name,
    -- d.expect_dish_code AS `应扣减菜品编码`,
    d.expect_dish_unicode,
    -- d.actual_dish_code AS `实际扣减菜品编码`,
    -- d.actual_dish_unicode AS `实际扣减子商品编码`,
    -- d.actual_material_code AS `实际扣减物料编码`,
    d.place_time,
    d.first_deduct_time,
    -- d.last_deduct_time AS `末次扣减时间`,
    CAST(d.expect_deduct_qty AS DOUBLE) AS expect_deduct_qty,
    CAST(d.actual_deduct_qty AS DOUBLE) AS actual_deduct_qty,
    s.order_total_cnt,
    d.exception_type,
    d.alarm_time,
    d.brand
FROM alarm_detail d
JOIN valid_order_stat s
    ON d.key = s.key
INNER JOIN (
    SELECT store_name
    FROM argo_2.dwd_algo_material_recommend_check_df
    WHERE ds=MAX_PT('argo_2.dwd_algo_material_recommend_check_df')
    GROUP BY store_name
)check on d.store_name=check.store_name
WHERE d.store_name IS NOT NULL
;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_jxc_takeout_order_alarm_di
--             (
--                 store_code        STRING   COMMENT '对内门店编码',
--                 store_name        STRING   COMMENT '对内门店名称',
--                 yx_shop_code      STRING   COMMENT '对外门店编码',
--                 yx_shop_name      STRING   COMMENT '对外门店名称',
--                 trade_no          STRING   COMMENT '云徙订单号',
--                 platform          STRING   COMMENT '平台',
--                 product_line      STRING   COMMENT '业务线',
--                 tenant_id         STRING   COMMENT '租户ID',
--                 order_code        STRING   COMMENT '渠道订单号',
--                 package_name      STRING   COMMENT '套餐名称',
--                 sub_item_name     STRING   COMMENT '子商品名称',
--                 expect_dish_unicode  STRING   COMMENT '子商品编码',
--                 place_time        DATETIME COMMENT '订单时间',
--                 first_deduct_time DATETIME COMMENT '扣减时间',
--                 expect_deduct_qty DOUBLE   COMMENT '应扣减数量',
--                 actual_deduct_qty DOUBLE   COMMENT '实际扣减数量',
--                 order_total_cnt   DOUBLE   COMMENT '订单总数',
--                 exception_type    STRING   COMMENT '异常类型',
--                 alarm_time        DATETIME COMMENT '报警时间',
--                 brand             STRING   COMMENT '品牌'
--             ) 
-- COMMENT '外卖订单异常报警数据'
-- PARTITIONED BY(ds STRING)
-- ;