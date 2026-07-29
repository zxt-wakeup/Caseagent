--@exclude_output=argo_2_dev.dwd_jxc_afternoon_trans_inventory_chg
--odps sql 
--********************************************************************--
--创建时间:2026-05-11 09:38:12
--创建者:张文修-宋振组 
--所属主题：供应链
--功能说明：进销存-午后新增在途变化表，用于二次补货
--加工逻辑：计算今天 11 点与当前小时的在途变化：onthewaynum_decrease / onthewaynum_increase
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_afternoon_trans_inventory_chg_hf (
--     store_code                         STRING COMMENT '门店编码',
--     shop_id                            STRING COMMENT 'POS门店编码',
--     shopname                           STRING COMMENT '门店名称',
--     material_group_id                  STRING COMMENT '物料组ID',
--     material_code                      STRING COMMENT '物料编码',
--     material_name                      STRING COMMENT '物料名称',
--     sap_unit_name                      STRING COMMENT 'SAP单位名称',
--     sap_unit_code                      STRING COMMENT 'SAP单位编码',
--     onthewaynum_decrease               DOUBLE COMMENT '11点至当前时间在途减少数量',
--     onthewaynum_increase               DOUBLE COMMENT '11点至当前时间在途增加数量'
-- )
-- COMMENT '进销存-午后新增在途变化表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmddhh格式）');



WITH order_base AS (
    -- 全量在途变化口径的订单基础表
    SELECT
        order_code,
        customer_code,
        delivery_date,
        order_status,
        order_storage_type,
        create_time,
        ds,
        hh
    FROM udi.src_supc_gyl_t_hi_order_hh_df
    WHERE ds = ${today}
      AND hh IN (${hour}, 11)
      AND NVL(order_storage_type, '') NOT IN ('FRCKH-NDZZHKH', 'FRCKH-DZZHKH')  -- 过滤大宗杂货订单
      AND TO_CHAR(delivery_date, 'yyyymmdd') = ${today}     -- 限制配送日期为今天的订单
      AND (hh <> 11 OR NVL(order_status, '') <> 'cancel') -- 11点快照过滤取消订单，当前快照保留所有订单用于后续对比
      AND create_time <= TO_DATE(                           -- 过滤创建时间晚于当前快照时点的订单
        CONCAT(
            SUBSTR(${today}, 1, 4), '-',
            SUBSTR(${today}, 5, 2), '-',
            SUBSTR(${today}, 7, 2), ' ',
            LPAD(${hour}, 2, '0'), ':00:00'
        ),
        'yyyy-mm-dd hh:mi:ss'
    )
),

order_item AS (
    -- 订单明细表：取订单对应物料、实发数量、单位、行号等
    SELECT
        order_code,
        sap_product_code,
        item_status,
        NVL(real_ship_num, order_num) AS real_ship_num,    -- 实发数量为空时用下单数量兜底
        unit_no,
        line_no,
        gaia_product_code,
        ds,
        hh
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
    WHERE ds = ${today}
      AND hh IN (${hour}, 11)
      AND (hh <> 11 OR NVL(item_status, '') NOT IN ('cancel', 'reject')) -- 11点快照过滤取消/拒绝项目，当前快照保留所有项目用于后续对比
),

org_base AS (
    -- 门店组织表：通过 customer_code/code 补 sap 门店编码和门店简称
    SELECT
        code,
        sap_code,
        short_name,
        ds,
        hh
    FROM udi.ods_supc_gyl_t_base_organization_hh_df
    WHERE ds = ${today}
      AND hh IN (${hour}, 11)
),

receive_detail AS (
    -- 收货单明细表：用于判断订单项是否已签收
    SELECT
        open_bill_id,
        receiving_status,
        receive_time,
        material_id,
        line_no,
        open_bill_status,
        sku_id,
        consignment_order_item_status,
        submit_receive_time,
        ds,
        hh
    FROM udi.ods_chain_scm_receive_bill_detail_used_inventory_hf
    WHERE ds = ${today}
      AND hh IN (${hour}, 11)
),

material_unit AS (
    -- 物料单位换算表：将订单单位数量换算到基础单位
    SELECT
        material_name,
        material_code,
        material_unit_code,
        unit_denominator,
        material_base_unit_code,
        material_base_unit_name,
        unit_molecule
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),

store_org AS (
    -- 门店映射表：将 sap_store_id 映射到 pos_store_id / store_code / store_name
    SELECT
        pos_store_id,
        store_code,
        store_name,
        sap_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),


material_group AS (
    -- 物料组关系表：将物料聚合到 material_group_id，并提供替换组换算比例
    SELECT
        material_group_id,
        material_code,
        material_name,
        sap_unit_code,
        sap_unit_name,
        CAST(conversion_scale AS DOUBLE) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND dr = 'N'
      AND material_group_id IS NOT NULL
),

order_item_all as (
    -- 订单明细表
    SELECT
        a.ds,
        a.hh,
        a.order_code,
        a.customer_code,
        a.delivery_date,
        a.order_status,
        a.order_storage_type,
        a.create_time,
        b.sap_product_code,
        b.item_status,
        b.real_ship_num,
        b.unit_no,
        b.line_no,
        b.gaia_product_code        
    FROM order_base a
    INNER JOIN order_item b
        ON a.order_code = b.order_code
       AND b.ds = a.ds
       AND b.hh = a.hh
),

-- =======================================================
-- 午后新增在途
-- =======================================================

order_item_afternoon_increase as (
    -- 午后新增在途：订单基础表
    -- 筛选今天午后创建、且截至当前小时已经创建、配送时间为今天、未取消的订单
    SELECT *
    FROM order_item_all
    WHERE hh = ${hour}                                     -- 午后新增只看当前小时快照
      AND TO_CHAR(create_time, 'yyyymmdd') = ${today}      -- 今天创建的订单
      AND HOUR(create_time) BETWEEN 11 AND ${hour}         -- 创建小时范围在 11 点至当前小时
      AND order_status <> 'cancel'                         -- 过滤取消订单
      AND NVL(item_status, '') NOT IN ('cancel', 'reject') -- 过滤取消/拒绝订单项
), 


afternoon_increase_table1 AS (
    -- 午后新增在途：订单详情关联门店、收货单
    SELECT
        a.order_code,
        a.customer_code,
        a.delivery_date,
        a.order_status,
        a.order_storage_type,
        a.create_time,
        a.ds,
        a.hh,
        a.sap_product_code,
        a.item_status,
        a.real_ship_num,
        a.unit_no,
        c.sap_code,
        c.short_name,
        ce.receive_time,
        ce.receiving_status,
        ce.submit_receive_time,
        IF(ce.open_bill_id IS NOT NULL, 1, 0) AS is_matched,
        CASE
            WHEN ce.receiving_status = 1 THEN 1
            WHEN a.order_storage_type = 'FRCKH-ZGKC'
                 AND ce.open_bill_status = 'receipt' THEN 1
            WHEN a.order_storage_type <> 'FRCKH-ZGKC'
                 AND ce.consignment_order_item_status = 'SIGN' THEN 1
            ELSE 0
        END AS receiving_status_new
    FROM order_item_afternoon_increase a
    INNER JOIN org_base c
        ON a.customer_code = c.code
       AND c.ds = a.ds
       AND c.hh = a.hh
    LEFT JOIN receive_detail ce
        ON a.order_code = ce.open_bill_id
       AND a.sap_product_code = ce.material_id
       AND a.gaia_product_code = ce.sku_id
       AND ce.ds = a.ds
       AND ce.hh = a.hh
       AND (ce.line_no IS NULL OR ce.line_no = a.line_no)
    WHERE (
        (
            NVL(ce.open_bill_status, '') NOT IN ('cancel', 'reject')
            AND NVL(ce.consignment_order_item_status, '') NOT IN ('CANCEL')
        )
        OR ce.open_bill_id IS NULL
    )
),


afternoon_increase_table2 AS (
    -- 午后新增在途过滤：午后创建订单中，当前仍未签收/仍在途的订单项
    SELECT *
    FROM afternoon_increase_table1
    WHERE (
        (
            is_matched = 1
            AND receiving_status_new = 0
        )
        OR (
            is_matched = 0
            AND order_status = 'process'
            AND item_status IN ('ready', 'delivery', 'init')
        )
    )
),

afternoon_increase_table3 AS (
    -- 午后新增在途：补充单位换算和门店信息
    SELECT
        d.*,
        e.material_name,
        e.unit_denominator,
        e.material_base_unit_code,
        e.material_base_unit_name,
        e.unit_molecule,
        f.pos_store_id,
        f.store_code,
        f.store_name, 
        NVL(g.material_group_id,'X') AS material_group_id,
        CAST(NVL(g.conversion_scale,1) AS DOUBLE ) AS conversion_scale
    FROM afternoon_increase_table2 d
    LEFT JOIN material_unit e
        ON d.sap_product_code = e.material_code
       AND d.unit_no = e.material_unit_code
    INNER JOIN store_org f
        ON d.sap_code = f.sap_store_id
    LEFT JOIN material_group g
        ON d.sap_product_code = g.material_code
),

afternoon_increase_table4 AS (
    -- 午后新增在途：按门店 + material_code 聚合，并换算到基础单位
    SELECT
        store_code,
        MAX(store_name) AS shopname,
        pos_store_id AS shop_id,
        sap_product_code AS material_code,
        MAX(material_name) AS material_name, 
        CAST(SUM(NVL(real_ship_num * unit_molecule / unit_denominator, 0)) AS DOUBLE) AS afternoon_increase_num,
        material_group_id,
        conversion_scale
    FROM afternoon_increase_table3
    GROUP BY
        store_code,
        pos_store_id,
        sap_product_code,
        material_group_id,
        conversion_scale
),

afternoon_increase_table5 AS (    
    -- 午后新增在途：按门店 + material_group_id 聚合
    SELECT
        store_code,
        shop_id,
        MAX(shopname) AS shopname,
        material_group_id,
        SUM(afternoon_increase_num * conversion_scale) AS afternoon_increase_num
    FROM afternoon_increase_table4 
    WHERE material_group_id <> 'X' -- 聚合有物料组的条目
    GROUP BY
        store_code,
        shop_id,
        material_group_id
),

afternoon_increase_result AS (
    -- 午后新增在途：从物料组维度展开到物料维度
    SELECT
        a.store_code,
        a.shop_id,
        a.shopname,
        g.material_code,
        a.material_group_id,
        ROUND(a.afternoon_increase_num / g.conversion_scale, 2) AS onthewaynum_increase
    FROM afternoon_increase_table5 a
    LEFT JOIN material_group g
        ON a.material_group_id = g.material_group_id
    UNION ALL  
    SELECT 
        b.store_code,   
        b.shop_id,
        b.shopname,
        b.material_code,
        b.material_group_id,
        b.afternoon_increase_num AS onthewaynum_increase
    FROM afternoon_increase_table4 b
    WHERE b.material_group_id = 'X' -- 加入没有物料组的条目 
),

-- =======================================================
-- 午后取消在途
-- =======================================================

order_item_11 as (
    -- 午后取消在途：11点在途订单
    SELECT 
        ds,
        hh,
        order_code,
        customer_code,
        delivery_date,
        order_status as order_status_11,
        order_storage_type,
        create_time,
        sap_product_code,
        item_status as item_status_11,
        real_ship_num,
        unit_no,
        line_no,
        gaia_product_code
    FROM order_item_all
    WHERE hh = 11                                          -- 11点快照
      AND order_status <> 'cancel'                         -- 过滤取消订单
      AND NVL(item_status, '') NOT IN ('cancel', 'reject') -- 过滤取消/拒绝订单项
), 

order_item_now as (
    -- 午后取消在途：当前时点在途订单
    SELECT 
        order_code,
        order_status as order_status_now,
        sap_product_code,
        item_status as item_status_now,
        line_no
    FROM order_item_all
    WHERE hh = ${hour}                                     -- 当前小时快照
      AND (order_status = 'cancel'                         -- 订单状态为取消 或 订单项状态为取消/拒绝
      OR NVL(item_status, '') IN ('cancel', 'reject')) -- 过滤取消/拒绝订单项
),


order_item_afternoon_cancel as (
    -- 午后取消在途：查询 订单项在 11 点时未取消，但当前时点被取消的订单项
    SELECT 
        a.order_code,
        a.customer_code,
        delivery_date,
        a.order_status_11,
        b.order_status_now,
        a.order_storage_type,
        a.create_time,
        a.ds,
        a.hh,
        a.sap_product_code,
        a.item_status_11,
        b.item_status_now,
        a.real_ship_num,
        a.unit_no 
    FROM order_item_11 a
    inner join order_item_now b
    on a.order_code = b.order_code
    AND a.sap_product_code = b.sap_product_code
    AND (
        a.line_no IS NULL
        OR b.line_no IS NULL
        OR a.line_no = b.line_no
    )
),

afternoon_cancel_table1 AS (
    -- 午后取消在途：订单详情关联门店、收货单
    SELECT
        a.ds,
        a.hh,
        a.order_code,
        a.create_time,
        a.customer_code,
        c.short_name,
        f.pos_store_id,
        f.store_code,
        f.store_name,
        f.sap_store_id, 
        a.delivery_date,
        a.order_status_now,
        a.item_status_now,
        a.order_storage_type,
        a.sap_product_code AS material_code,
        COALESCE(e.material_name, g.material_name) AS material_name,
        e.unit_denominator,
        e.material_base_unit_code,
        e.material_base_unit_name,
        e.unit_molecule,
        a.real_ship_num,
        a.unit_no,
        NVL(g.material_group_id,'X') AS material_group_id,
        CAST(NVL(g.conversion_scale,1) AS DOUBLE ) AS conversion_scale
    FROM order_item_afternoon_cancel a
    INNER JOIN org_base c
        ON a.customer_code = c.code
       AND c.ds = a.ds
       AND c.hh = a.hh
    INNER JOIN store_org f
        ON c.sap_code = f.sap_store_id
    LEFT JOIN material_unit e
        ON a.sap_product_code = e.material_code
       AND a.unit_no = e.material_unit_code
    LEFT JOIN material_group g
        ON a.sap_product_code = g.material_code
),

afternoon_cancel_table2 AS (
    -- 午后取消在途：按门店 + material_code 聚合，并换算到基础单位
    SELECT
        store_code,
        MAX(store_name) AS shopname,
        pos_store_id AS shop_id,
        material_code,
        MAX(material_name) AS material_name,
        CAST(SUM(NVL(real_ship_num * unit_molecule / unit_denominator, 0)) AS DOUBLE) AS afternoon_cancel_num,
        material_group_id,
        conversion_scale
    FROM afternoon_cancel_table1
    GROUP BY
        store_code,
        pos_store_id,
        material_code,
        material_group_id,
        conversion_scale
),

afternoon_cancel_table3 AS (
    -- 午后取消在途：按门店 + material_group_id 聚合
    SELECT
        store_code,
        shop_id,
        MAX(shopname) AS shopname,
        material_group_id,
        SUM(afternoon_cancel_num * conversion_scale) AS afternoon_cancel_num
    FROM afternoon_cancel_table2 
    WHERE material_group_id <> 'X' -- 聚合有物料组的条目
    GROUP BY
        store_code,
        shop_id,
        material_group_id
),


afternoon_cancel_result AS (
    -- 午后取消在途：从物料组维度展开到物料维度
    SELECT
        a.store_code,
        a.shop_id,
        a.shopname,
        g.material_code,
        a.material_group_id,
        ROUND(a.afternoon_cancel_num / g.conversion_scale, 2) AS onthewaynum_decrease
    FROM afternoon_cancel_table3 a
    LEFT JOIN material_group g
        ON a.material_group_id = g.material_group_id
    UNION ALL  
    SELECT 
        b.store_code,   
        b.shop_id,
        b.shopname,
        b.material_code,
        b.material_group_id,
        b.afternoon_cancel_num AS onthewaynum_decrease
    FROM afternoon_cancel_table2 b
    WHERE b.material_group_id = 'X' -- 加入没有物料组的条目 
),

-- =======================================================
-- 整合输出
-- =======================================================

combine_result AS (
    -- 最终结果：合并新增在途、取消在途
    SELECT
        COALESCE(c.store_code, a.store_code) AS store_code,
        COALESCE(c.shop_id, a.shop_id) AS shop_id,
        COALESCE(c.shopname, a.shopname) AS shopname,
        COALESCE(c.material_group_id, a.material_group_id) AS material_group_id,
        COALESCE(c.material_code, a.material_code) AS material_code,

        NVL(b.material_name,'X') AS material_name,
        NVL(b.sap_unit_name,'X') AS sap_unit_name,
        NVL(b.sap_unit_code,'X') AS sap_unit_code,

        NVL(a.onthewaynum_decrease, 0) AS onthewaynum_decrease,
        NVL(c.onthewaynum_increase, 0) AS onthewaynum_increase

    FROM afternoon_increase_result c
    FULL OUTER JOIN afternoon_cancel_result a
        ON c.store_code = a.store_code
       AND c.shop_id = a.shop_id
       AND c.material_code = a.material_code

    LEFT JOIN (
        SELECT
            material_code,
            material_name,
            sap_unit_code,
            sap_unit_name
        FROM material_group
    ) b
        ON COALESCE(c.material_code, a.material_code) = b.material_code
)

-- select * from afternoon_cancel_result


INSERT OVERWRITE TABLE argo_2.dwd_jxc_afternoon_trans_inventory_chg_hf PARTITION(ds='${todayhh}')
SELECT * FROM combine_result; 

-- INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_afternoon_trans_inventory_chg_hf PARTITION(ds='${todayhh}')
-- SELECT
--     store_code,
--     shop_id,
--     shopname,
--     material_group_id,
--     material_code,
--     material_name,
--     sap_unit_name,
--     sap_unit_code,
--     onthewaynum_decrease,
--     onthewaynum_increase
-- FROM argo_2.dwd_jxc_afternoon_trans_inventory_chg_hf
-- WHERE ds = '${todayhh}'
-- ;

