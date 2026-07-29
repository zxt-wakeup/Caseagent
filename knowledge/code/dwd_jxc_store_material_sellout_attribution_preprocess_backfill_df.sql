--@exclude_input=argo_2.dwd_material_recommend_num_di
--@exclude_input=udi.src_chain_scm_material_change_record_hi_front
--@exclude_input=argo_2.dwd_material_relate_priority_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--@exclude_input=alg_prd.ads_material_recommend_num_di
--@exclude_output=argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
--@exclude_input=alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di
--@exclude_input=argo_2_dev.dwd_jxc_store_dish_data_base_df
--@exclude_input=argo_2.dwd_jxc_store_material_data_base_df
--@exclude_input=argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
--@exclude_input=argo_2.ads_material_recommend_num_di
--@exclude_input=argo_2.ads_check_strategy_log_di
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=udi.ods_chain_scm_receive_bill_detail_used_inventory_hf
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-15 09:43:09
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
-- 1.读取菜品沽清
-- 菜品沽清归因底表
dish_sellout_reason_base AS (
    SELECT
        adb_time
        , store_code
        , dish_code
        , dish_name
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , onthewaynum_adb_time_add_1 as onthewaynum_adb_time
        , reason_level_1
        , reason_level_2
        , real_inventory_hc_adb_time_add_1
        , real_ship_num
        , qty_adb_time_add_1
    FROM alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di -- 从2025-06-13开始有数
    WHERE ds = '${bizdate}'
    and adb_time = '${bizdate}'
)

--- 去重
, dish_sellout_reason_dedup AS (
    SELECT *
    FROM (
        SELECT
            *
            , ROW_NUMBER() OVER (
                PARTITION BY 
                    adb_time
                    , store_code
                    , dish_code
                    , material_code
                    , create_time
                    , reason_level_2
                ORDER BY cancle_time DESC   
            ) AS rn
        FROM dish_sellout_reason_base
    ) t
    WHERE rn = 1
)

-- 2. 数据大盘信息
-- 菜品物料缺货底表
, store_dish_material_sellout_info as (
    select pos_store_id 
        , store_code
        , dish_code
        , max(is_dish_sale) as is_dish_sale
        , max(dish_sellout_numerator) as dish_sellout_numerator
        , max(material_sellout_numerator) as material_group_sellout_numerator -- 菜品bom中有多少个物料组缺货
        , biz_date 
    from argo_2_dev.dwd_jxc_store_dish_data_base_df  -- 从2026-01-21开始有数
    where ds = '${bizdate}'
    group by store_code
        , pos_store_id
        , dish_code
        , biz_date
)

-- 物料信息、菜品信息
,store_material_dashboard as (
    select store_code
        , material_code
        , material_group_id
        , sellout_dish
        , sellout_numerator as material_sellout_numerator
        , CASE WHEN material_group_id is null then sellout_numerator else replace_sellout_numerator end as replace_sellout_numerator --没有物料组用物料自身的sellout填充
        , ds 
    from argo_2.dwd_jxc_store_material_data_base_df -- 从2026-01-21开始有数
    where ds ='${bizdate}'
)

, dish_sellout_reason_info as (
    select a.*, 
        b.pos_store_id,
        b.is_dish_sale,
        b.dish_sellout_numerator,
        b.material_group_sellout_numerator,
        c.material_group_id,
        c.sellout_dish,
        c.material_sellout_numerator,
        c.replace_sellout_numerator
from dish_sellout_reason_dedup a 
left join store_dish_material_sellout_info b 
    on a.store_code = b.store_code
    and a.dish_code = b.dish_code 
    and a.adb_time = b.biz_date 
left join store_material_dashboard c
    on a.store_code = c.store_code
    and a.material_code = c.material_code 
    and a.adb_time = c.ds 
)

-- 2. 打标签（是否进入物料缺货归因）
,dish_sellout_reason_divide AS (
    SELECT
        adb_time
        , store_code
        , pos_store_id
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , material_group_id
        , material_sellout_numerator
        , replace_sellout_numerator
        , sellout_dish
        , reason_level_1
        , reason_level_2
        , CASE
            WHEN reason_level_2 IN ('门店减量', '门店漏开', '其他', '', '正向销售波动', '售完下架')   --- 选取沽清归因对应订货链路的条目
                 OR reason_level_2 IS NULL
            THEN 2
            WHEN reason_level_2 = '备菜计划不足'        --- 选取备菜计划计划情况2的条目，判断是否缺货
                 AND (
                     (real_inventory_hc_adb_time_add_1 - NVL(real_ship_num, 0) > 0 AND qty_adb_time_add_1 > 0)
                     OR (
                         real_inventory_hc_adb_time_add_1 <= 0 
                         AND NVL(onthewaynum_adb_time, 0) = 0 
                         AND qty_adb_time_add_1 > 0
                     )
                 )
            THEN 3
            ELSE 1
          END AS category
    FROM dish_sellout_reason_info t
)

,dish_sellout_reason_classify AS (
    SELECT
        adb_time
        , store_code
        , pos_store_id
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , material_group_id
        , material_sellout_numerator
        , replace_sellout_numerator
        , sellout_dish
        , reason_level_1
        , reason_level_2
        , CASE
            WHEN category>1 and replace_sellout_numerator>0 -- 物料组缺货
            THEN 1 ELSE 0 END AS order_issue_flag
    FROM dish_sellout_reason_divide t
)
-- 3.关联订货链路数据
,store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df --从2025-10-14有数
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
    union all 
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_old_code as store_code, -- 20260331 前门店有老编码
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df --从2025-10-14有数
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL    
)

, unit_base as (
    SELECT  material_base_unit_code
        ,material_unit_code
        ,material_code
        ,unit_denominator
        ,unit_molecule
FROM    argo_2.dwd_jxc_scm_material_unit_base_df -- 从2025-09-23有数
WHERE   ds = '${bizdate}'
)

-- 筛选物料归因范围、case集
,material_sellout_raw AS (
    SELECT *
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    store_code,
                    dish_code,
                    material_code,
                    reason_level_2
                ORDER BY adb_time DESC
            ) AS rn
        FROM dish_sellout_reason_classify
        WHERE adb_time = '${bizdate}'
        --   and order_issue_flag = 1   --- 只归因订货问题
    ) t
    WHERE rn = 1
)

,badcase AS (
    select adb_time
        , a.store_code
        , b.pos_store_id
        , b.customer_code
        , b.store_name
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , material_group_id
        , sellout_dish
        , material_sellout_numerator 
        , replace_sellout_numerator
        , create_time
        , cancle_time
        , material_code
        , material_name
        , reason_level_1
        , reason_level_2 
        , order_issue_flag
    from material_sellout_raw a 
    left join store_org_raw b 
    on a.store_code = b.store_code
)

,badcase_key AS (
    SELECT  DISTINCT
            pos_store_id
            ,customer_code
            ,material_code
    FROM    badcase 
)


-- 2. 匹配信息
--- 可售卖菜品对应的物料和门店
,dish_status AS (
    SELECT distinct material_code, pos_store_id 
    from argo_2.dwd_dish_status_df  -- 从2025-10-13有数
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
)

--- 门店物料开货配置
,open_goods_shop_material AS (
    SELECT  DISTINCT
            a.pos_store_id
            ,a.material_code
            ,1 AS open_goods
            ,SUBSTR(a.ds,1,8) AS config_date
    FROM    argo_2.dwd_jxc_store_material_base_df a -- 从2025-10-09有数
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   a.ds = CONCAT('${bizdate}', '11')
)

-- ###################################################################################################
-- ###################################################################################################
-- -- 0. 最近30天(2026-05-26后)
-- -- 订货日
-- ,real_order_head AS (
--     SELECT  a.order_code
--             ,a.customer_code
--             ,TO_CHAR(a.create_time,'yyyymmdd') AS order_date
--             ,a.ds
--             ,a.delivery_date
--             ,a.order_status 
--             ,case when a.order_status = 'cancel' then 1 else 0 end as order_cancel
--     FROM    udi.ods_supc_gyl_t_hi_order_hh_df a
--     INNER JOIN (
--                 SELECT DISTINCT customer_code
--                 FROM badcase_key
--             ) bk
--     ON      a.customer_code = bk.customer_code
--     WHERE   a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
--             AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
--     AND     a.hh = '23'
--     AND     a.order_status IN ('finish','process','cancel')
--     AND     TO_CHAR(a.create_time, 'yyyymmdd') < '${bizdate}'
--     AND     TO_CHAR(a.create_time,'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') --- 过滤近30天的订货
--     AND     REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}' 
-- )


-- ,real_order_item AS (
--     SELECT  b.order_code
--             ,b.sap_product_code
--             ,b.line_no
--             ,b.gaia_product_code
--             ,b.order_num AS org_order_num
--             ,NVL(b.real_ship_num,b.order_num) AS real_ship_num
--             ,b.unit_no
--             ,b.ds
--             ,b.item_status
--             ,case when b.item_status = 'cancel' then 1 else 0 end as item_cancel
--     FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df b
--     INNER JOIN (
--                 SELECT DISTINCT material_code
--                 FROM badcase_key
--             ) bk
--     ON      b.sap_product_code = bk.material_code
--     WHERE   b.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
--             AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
--     AND     b.hh = '23'
--     AND     b.item_status IN ('ready','delivery','init','receipt','cancel')
-- )

-- ,real_order_raw AS (
--     SELECT  a.customer_code
--             ,b.sap_product_code
--             ,b.line_no
--             ,b.gaia_product_code
--             ,a.order_date
--             ,a.ds
--             ,b.org_order_num
--             ,case when a.order_cancel + b.item_cancel >0 then 0 else b.real_ship_num end as real_ship_num
--             ,b.unit_no
--             ,a.order_code
--             ,a.delivery_date
--             ,case when a.order_cancel + b.item_cancel >0 then 1 else 0 end as is_order_cancel    
--     FROM    real_order_head a
--     INNER JOIN real_order_item b
--     ON      a.order_code = b.order_code
--     AND     a.ds = b.ds
--     INNER JOIN badcase_key bk
--     ON      a.customer_code = bk.customer_code
--     AND     b.sap_product_code = bk.material_code
-- )

-- ,real_order_raw_dedup AS (
--     SELECT  customer_code
--             ,sap_product_code
--             ,line_no
--             ,gaia_product_code
--             ,order_date
--             ,ds
--             ,org_order_num
--             ,real_ship_num
--             ,is_order_cancel
--             ,unit_no
--             ,order_code
--             ,delivery_date
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY order_code, sap_product_code, line_no, gaia_product_code
--                             ORDER BY ds DESC, is_order_cancel DESC 
--                         ) AS rn
--                 FROM    real_order_raw a
--             ) t
--     WHERE   rn = 1
-- )

-- ,last_order_range AS (
--     SELECT  MIN(order_date) AS min_order_dt
--             ,MAX(order_date) AS max_order_dt
--     FROM    real_order_raw_dedup
-- )

-- ,receive_key AS (
--     SELECT  DISTINCT
--             order_code
--             ,sap_product_code
--             ,gaia_product_code
--             ,NVL(line_no, '') AS line_no_key
--     FROM    real_order_raw_dedup
-- )

-- -- 收货单明细表：用于判断订单项是否已签收
-- ,receive_detail AS (
--     SELECT  r.open_bill_id
--             ,r.receiving_status
--             ,r.receive_time
--             ,r.material_id
--             ,r.line_no
--             ,r.open_bill_status
--             ,r.sku_id
--             ,r.consignment_order_item_status
--             ,r.submit_receive_time
--             ,r.ds
--             ,r.receive_num
--     FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r
--     INNER JOIN receive_key k
--     ON      r.open_bill_id = k.order_code
--     AND     r.material_id = k.sap_product_code
--     AND     r.sku_id = k.gaia_product_code
--     AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
--     WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.hh = 23
--     AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
--                 AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
--             OR r.receive_time IS NULL)
--     AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
--             AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
--             OR r.open_bill_id IS NULL)
-- )

-- ,receive_detail_dedup AS (
--     SELECT  open_bill_id
--             ,receiving_status
--             ,receive_time
--             ,material_id
--             ,line_no
--             ,open_bill_status
--             ,sku_id
--             ,consignment_order_item_status
--             ,submit_receive_time
--             ,ds
--             ,receive_num
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
--                             ORDER BY ds DESC
--                                     ,submit_receive_time DESC
--                                     ,receive_time DESC
--                         ) AS rn
--                 FROM    receive_detail a
--             ) t
--     WHERE   rn = 1
-- )

-- ,real_order_receive_raw AS (
--     SELECT  a.customer_code
--             ,a.sap_product_code
--             ,a.order_code
--             ,a.line_no
--             ,a.gaia_product_code
--             ,a.order_date
--             ,a.org_order_num
--             ,a.real_ship_num
--             ,a.is_order_cancel
--             ,b.receive_num
--             ,b.receiving_status
--             ,b.receive_time
--             ,b.open_bill_status
--             ,b.consignment_order_item_status
--             ,b.submit_receive_time
--             ,a.unit_no
--             ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
--             ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
--             ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
--     FROM    real_order_raw_dedup a
--     LEFT JOIN receive_detail_dedup b
--     ON      a.order_code = b.open_bill_id
--     AND     a.sap_product_code = b.material_id
--     AND     a.gaia_product_code = b.sku_id
--     AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
-- )

-- ,real_order_receive AS (
--     SELECT  a.customer_code
--             ,a.sap_product_code
--             ,a.line_no
--             ,a.gaia_product_code
--             ,a.order_date
--             ,a.est_receive_dt
--             ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
--             ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
--             ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
--             ,max(is_order_cancel) as is_order_cancel
--     FROM    real_order_receive_raw a
--     INNER JOIN unit_base c
--     ON      a.sap_product_code = c.material_code
--     AND     a.unit_no = c.material_unit_code
--     GROUP BY a.customer_code
--              ,a.sap_product_code
--              ,a.line_no
--              ,a.gaia_product_code
--              ,a.order_date
--              ,a.est_receive_dt
-- )



-- -- 1. 最近30-48天(2026-05-25前，开货日最早可取到4月24日，推荐订货日取前11天，所以可以统计的区间为5月6日至5月24日)

-- ,earliest_date AS (  --- 订单表只保存最近8天数据，取最早数据日期用于调整历史取数分区
--     SELECT MIN(ds) AS min_ds
--     FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
-- )

-- --- 订货日
-- ,real_order_head AS (
--     SELECT  a.order_code
--             ,a.customer_code
--             ,TO_CHAR(a.create_time,'yyyymmdd') AS order_date
--             ,a.ds
--             ,a.delivery_date
--             ,a.order_status 
--             ,case when a.order_status = 'cancel' then 1 else 0 end as order_cancel
--     FROM    udi.ods_supc_gyl_t_hi_order_hh_df a -- 只保留最近30天分区，分区中有最近55天order数据
--     CROSS JOIN earliest_date e
--     INNER JOIN (
--                 SELECT DISTINCT customer_code
--                 FROM badcase_key
--             ) bk
--     ON      a.customer_code = bk.customer_code
--     WHERE   a.ds = GREATEST('${bizdate}', e.min_ds)
--     AND     a.hh = '23'
--     AND     a.order_status IN ('finish','process','cancel')
--     AND     TO_CHAR(a.create_time, 'yyyymmdd') < '${bizdate}'
--     AND     TO_CHAR(a.create_time,'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') --- 过滤近30天的订货
--     AND     REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}' 
-- )
 
-- ,real_order_item AS (
--     SELECT  b.order_code
--             ,b.sap_product_code
--             ,b.line_no
--             ,b.gaia_product_code
--             ,b.order_num AS org_order_num
--             ,NVL(b.real_ship_num,b.order_num) AS real_ship_num
--             ,b.unit_no
--             ,b.ds
--             ,b.item_status
--             ,case when b.item_status = 'cancel' then 1 else 0 end as item_cancel
--     FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df b  -- 只保留最近30天
--     CROSS JOIN earliest_date e
--     INNER JOIN (
--                 SELECT DISTINCT material_code
--                 FROM badcase_key
--             ) bk
--     ON      b.sap_product_code = bk.material_code
--     WHERE   b.ds = GREATEST('${bizdate}', e.min_ds)
--     AND     b.hh = '23'
--     AND     b.item_status IN ('ready','delivery','init','receipt','cancel')
-- )

-- ,real_order_raw AS (
--     SELECT  a.customer_code
--             ,b.sap_product_code
--             ,b.line_no
--             ,b.gaia_product_code
--             ,a.order_date
--             ,a.ds
--             ,b.org_order_num
--             ,case when a.order_cancel + b.item_cancel >0 then 0 else b.real_ship_num end as real_ship_num
--             ,b.unit_no
--             ,a.order_code
--             ,a.delivery_date
--             ,case when a.order_cancel + b.item_cancel >0 then 1 else 0 end as is_order_cancel    
--     FROM    real_order_head a
--     INNER JOIN real_order_item b
--     ON      a.order_code = b.order_code
--     AND     a.ds = b.ds
--     INNER JOIN badcase_key bk
--     ON      a.customer_code = bk.customer_code
--     AND     b.sap_product_code = bk.material_code
-- )

-- ,real_order_raw_dedup AS (
--     SELECT  customer_code
--             ,sap_product_code
--             ,line_no
--             ,gaia_product_code
--             ,order_date
--             ,ds
--             ,org_order_num
--             ,real_ship_num
--             ,is_order_cancel
--             ,unit_no
--             ,order_code
--             ,delivery_date
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY order_code, sap_product_code, line_no, gaia_product_code
--                             ORDER BY ds DESC, is_order_cancel DESC 
--                         ) AS rn
--                 FROM    real_order_raw a
--             ) t
--     WHERE   rn = 1
-- )

-- ,last_order_range AS (
--     SELECT  MIN(order_date) AS min_order_dt
--             ,MAX(order_date) AS max_order_dt
--     FROM    real_order_raw_dedup
-- )

-- ,receive_key AS (
--     SELECT  DISTINCT
--             order_code
--             ,sap_product_code
--             ,gaia_product_code
--             ,NVL(line_no, '') AS line_no_key
--     FROM    real_order_raw_dedup
-- )

-- -- 收货单明细表：用于判断订单项是否已签收
-- ,receive_detail AS (
--     SELECT  r.open_bill_id
--             ,r.receiving_status
--             ,r.receive_time
--             ,r.material_id
--             ,r.line_no
--             ,r.open_bill_status
--             ,r.sku_id
--             ,r.consignment_order_item_status
--             ,r.submit_receive_time
--             ,r.ds
--             ,r.receive_num
--     FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r -- 只保留最近5日分区，分区含2023年至今天结果
--     INNER JOIN receive_key k
--     ON      r.open_bill_id = k.order_code
--     AND     r.material_id = k.sap_product_code
--     AND     r.sku_id = k.gaia_product_code
--     AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
--     WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.hh = 23
--     AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
--                 AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
--             OR r.receive_time IS NULL)
--     AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
--             AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
--             OR r.open_bill_id IS NULL)
-- )

-- ,receive_detail_dedup AS (
--     SELECT  open_bill_id
--             ,receiving_status
--             ,receive_time
--             ,material_id
--             ,line_no
--             ,open_bill_status
--             ,sku_id
--             ,consignment_order_item_status
--             ,submit_receive_time
--             ,ds
--             ,receive_num
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
--                             ORDER BY ds DESC
--                                     ,submit_receive_time DESC
--                                     ,receive_time DESC
--                         ) AS rn
--                 FROM    receive_detail a
--             ) t
--     WHERE   rn = 1
-- )

-- ,real_order_receive_raw AS (
--     SELECT  a.customer_code
--             ,a.sap_product_code
--             ,a.order_code
--             ,a.line_no
--             ,a.gaia_product_code
--             ,a.order_date
--             ,a.org_order_num
--             ,a.real_ship_num
--             ,a.is_order_cancel
--             ,b.receive_num
--             ,b.receiving_status
--             ,b.receive_time
--             ,b.open_bill_status
--             ,b.consignment_order_item_status
--             ,b.submit_receive_time
--             ,a.unit_no
--             ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
--             ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
--             ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
--     FROM    real_order_raw_dedup a
--     LEFT JOIN receive_detail_dedup b
--     ON      a.order_code = b.open_bill_id
--     AND     a.sap_product_code = b.material_id
--     AND     a.gaia_product_code = b.sku_id
--     AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
-- )

-- ,real_order_receive AS (
--     SELECT  a.customer_code
--             ,a.sap_product_code
--             ,a.line_no
--             ,a.gaia_product_code
--             ,a.order_date
--             ,a.est_receive_dt
--             ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
--             ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
--             ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
--             ,max(is_order_cancel) as is_order_cancel
--     FROM    real_order_receive_raw a
--     INNER JOIN unit_base c
--     ON      a.sap_product_code = c.material_code
--     AND     a.unit_no = c.material_unit_code
--     GROUP BY a.customer_code
--              ,a.sap_product_code
--              ,a.line_no
--              ,a.gaia_product_code
--              ,a.order_date
--              ,a.est_receive_dt
-- )

-- ###################################################################################################
-- 2. 50天前(2026-04-24前)

,real_order_raw_dedup AS (
    SELECT  *
    FROM (
        SELECT  a.order_code
                ,a.customer_code
                ,REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') AS order_date
                ,a.recent_delivery_date AS delivery_date
                ,a.recent_ship_num AS real_ship_num
                ,a.material_code as sap_product_code
                ,'' AS org_order_num
                ,0 AS is_order_cancel
                ,a.unit_no
                ,a.ds
                ,ROW_NUMBER() OVER (
                    PARTITION BY a.order_code,
                                 a.customer_code,
                                 REPLACE(SUBSTR(a.create_time, 1, 10), '-', ''),
                                 a.material_code
                    ORDER BY a.ds DESC
                ) AS rn
        FROM    alg_prd.ads_algo_recent_delivery_df a -- 最早有2025-03-17数据
        INNER JOIN (SELECT DISTINCT customer_code FROM badcase_key) bk
        ON      a.customer_code = bk.customer_code
        WHERE   SUBSTR(a.ds,1,8) BETWEEN TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd')),'yyyymmdd') AND '${bizdate}'
        AND     SUBSTR(a.ds,9,2) = '14'
        AND     REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') < '${bizdate}'
        AND     REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd')),'yyyymmdd')
        AND     REPLACE(SUBSTR(a.recent_delivery_date, 1, 10), '-', '') BETWEEN TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd')),'yyyymmdd') AND '${bizdate}'
    ) t
    WHERE rn = 1
)

,last_order_range AS (
    SELECT  MIN(order_date) AS min_order_dt
            ,MAX(order_date) AS max_order_dt
    FROM    real_order_raw_dedup
)

,receive_key AS (
    SELECT  DISTINCT
            order_code
            ,sap_product_code
    FROM    real_order_raw_dedup
)


-- 收货单明细表：用于判断订单项是否已签收
,receive_detail AS (
    SELECT  r.open_bill_id
            ,r.receiving_status
            ,r.receive_time
            ,r.material_id
            ,r.line_no
            ,r.open_bill_status
            ,r.sku_id
            ,r.consignment_order_item_status
            ,r.submit_receive_time
            ,r.ds
            ,r.receive_num
    FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r -- 只保留最近5日分区，分区含2023年至今天结果
    INNER JOIN receive_key k
    ON      r.open_bill_id = k.order_code
    AND     r.material_id = k.sap_product_code
    -- AND     r.sku_id = k.gaia_product_code
    -- AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
    WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.hh = 23
    AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
                AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
            OR r.receive_time IS NULL)
    AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
            AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
            OR r.open_bill_id IS NULL)
)

,receive_detail_dedup AS (
    SELECT  open_bill_id
            ,receiving_status
            ,receive_time
            ,material_id
            ,line_no
            ,open_bill_status
            ,sku_id
            ,consignment_order_item_status
            ,submit_receive_time
            ,ds
            ,receive_num
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
                            ORDER BY ds DESC
                                    ,submit_receive_time DESC
                                    ,receive_time DESC
                        ) AS rn
                FROM    receive_detail a
            ) t
    WHERE   rn = 1
)

,real_order_receive_raw AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.order_code
            ,b.line_no
            -- ,a.gaia_product_code
            ,a.order_date
            ,a.org_order_num
            ,a.real_ship_num
            ,a.is_order_cancel
            ,b.receive_num
            ,b.receiving_status
            ,b.receive_time
            ,b.open_bill_status
            ,b.consignment_order_item_status
            ,b.submit_receive_time
            ,a.unit_no
            ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
            ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
            ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
    FROM    real_order_raw_dedup a
    LEFT JOIN receive_detail_dedup b
    ON      a.order_code = b.open_bill_id
    AND     a.sap_product_code = b.material_id
    -- AND     a.gaia_product_code = b.sku_id
    -- AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
)

,real_order_receive AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.line_no
            -- ,a.gaia_product_code
            ,a.order_date
            ,a.est_receive_dt
            ,CAST(SUM(a.org_order_num) AS DOUBLE) AS org_order_qty
            ,CAST(SUM(NVL(a.real_ship_num,0)) AS DOUBLE) AS real_order_qty
            ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
            ,max(is_order_cancel) as is_order_cancel
    FROM    real_order_receive_raw a
    INNER JOIN unit_base c
    ON      a.sap_product_code = c.material_code
    AND     a.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,a.sap_product_code
             ,a.line_no
            --  ,a.gaia_product_code
             ,a.order_date
             ,a.est_receive_dt
)

-- ###################################################################################################
-- ###################################################################################################

--- 沽清之前的到货
,last_order AS (
    SELECT  customer_code
            ,sap_product_code
            ,order_date
            ,MAX(est_receive_dt) AS est_receive_dt
            ,SUM(real_order_qty) AS real_order_qty
            ,SUM(org_order_qty) AS org_order_qty
            ,SUM(received_qty_until_bizdate) AS received_qty_until_bizdate
            ,max(is_order_cancel) as is_order_cancel
    FROM    real_order_receive
    WHERE   est_receive_dt <= '${bizdate}'
    GROUP BY customer_code
             ,sap_product_code
             ,order_date
)

--- 最近算法推荐开货
,recommend_order AS (
    SELECT  DISTINCT
            SUBSTR(a.ds,1,8) AS ds
            ,a.store_code
            ,a.shop_id
            ,a.material_code
            ,a.recommendnum
            ,a.forecast
            ,a.forecast_after_tomorrow
            ,NVL(a.leading_time,1) AS leading_time
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + 1, 'dd'), 'yyyymmdd') AS sale_start_dt
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + CAST(NVL(a.day_diff,1) AS INT), 'dd'), 'yyyymmdd') AS sale_end_dt
            ,a.surplus_available_stock
            ,a.theory_stock
            ,a.trans_inventory_today
            ,a.trans_inventory_all_real
            ,a.open_num_low
            ,a.open_num_high
            ,IF(a.is_distribute = '是', 1, 0) AS is_distribute_flag
            ,IF(a.is_open_gyl = '是', 1, 0) AS open_gyl_flag
            ,IF(a.wastage = '是', 1, 0) AS wastage_material_flag
            ,NVL(a.day_diff, '1') AS day_diff
            ,IF(NVL(a.day_diff, '1') = '1', 1, 0) AS daily_material_flag
            ,status AS is_status
            ,1 AS is_recommend
    FROM    argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN badcase_key bk
    ON      a.shop_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')
    AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
    AND     SUBSTR(a.ds,9,2) = 11
    AND     a.is_order_day = '是'
)

,latest_recommend_order AS (
    SELECT  ds AS recommend_date
            ,store_code
            ,shop_id
            ,material_code
            ,recommendnum
            ,forecast
            ,forecast_after_tomorrow
            ,leading_time
            ,sale_start_dt
            ,sale_end_dt
            ,day_diff
            ,is_recommend
            ,is_status
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY shop_id, material_code
                            ORDER BY ds DESC
                        ) AS rn
                FROM    recommend_order a
                WHERE   sale_start_dt <= '${bizdate}' --- 开货对应本次bp
                AND     sale_end_dt >= '${bizdate}' --- 开货对应本次bp
            ) t
    WHERE   rn = 1
)

-- 替换物料组
,replace_recommend AS (
    SELECT  
            -- lco.recommend_date,
            lco.shop_id
            ,c.material_group_id
            ,SUM(NVL(lco.recommendnum,0)) AS replace_recommendnum
            ,sum(NVL(lco.is_recommend,0)) AS replace_recommend_cnt
    FROM    latest_recommend_order lco
    INNER JOIN (SELECT DISTINCT material_code,material_group_id 
                FROM argo_2.src_jxc_scm_material_group_relation_df -- 从2025-10-10有数
                WHERE ds = CONCAT('${bizdate}', '11')
                AND dr = 'N'
                ) c
    ON      lco.material_code = c.material_code
    GROUP BY 
            -- lco.recommend_date,
             lco.shop_id
             ,c.material_group_id
)

--- 预测
,forecast AS (
    SELECT  recommend_date
            ,shop_id
            ,material_code
            ,SUM(CAST(NVL(SPLIT(forecast_item, ':')[1], '0') AS DOUBLE)) AS bp_forecast
    FROM    (
                SELECT  recommend_date
                        ,shop_id
                        ,material_code
                        ,sale_start_dt
                        ,sale_end_dt
                        ,forecast_item
                FROM    latest_recommend_order
                LATERAL VIEW explode(SPLIT(NVL(forecast, ''), ',')) exploded_table AS forecast_item
            ) t
    WHERE   SPLIT(forecast_item, ':')[0] >= sale_start_dt
    AND     SPLIT(forecast_item, ':')[0] <= sale_end_dt
    GROUP BY recommend_date
             ,shop_id
             ,material_code
)

--- bp库存变更汇总（bizdate前最早售卖日窗口）
,recommend_sale_range AS (
    SELECT  MIN(sale_start_dt) AS min_sale_start_dt
            ,MAX(sale_end_dt) AS max_sale_end_dt
    FROM    latest_recommend_order
)


-- ###################################################################################################
-- -- 1. 最近120天(2026-02-20至2026-06-25)
-- ,stock_change_raw AS (
--     SELECT  shop_id
--             ,material_code
--             ,change_amount
--             ,change_type
--             ,material_unit_code
--             ,change_time
--     FROM    (
--                 SELECT  a.shop_id
--                         ,a.material_code
--                         ,a.change_amount
--                         ,a.change_type
--                         ,a.material_unit_code
--                         ,a.change_time
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY a.id
--                             ORDER BY a.etl_time DESC
--                                     ,a.update_time DESC
--                                     ,a.create_time DESC
--                         ) AS rn
--                 FROM    udi.ods_chain_scm_material_change_record_df a -- 只保留最近8天分区，分区保留最近120天数据
--                 INNER JOIN badcase_key bk
--                 ON      a.shop_id = bk.pos_store_id
--                 AND     a.material_code = bk.material_code
--                 WHERE   a.ds <= GREATEST((SELECT max_sale_end_dt FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'))
--                 AND     a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
--                 AND     a.change_type IN ('REDUCE_SALE', 'ADD_ORDER_GOODS')
--                 AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') >= (SELECT min_sale_start_dt FROM recommend_sale_range)
--                 AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') <= (SELECT max_sale_end_dt FROM recommend_sale_range)
--             ) t
--     WHERE   rn = 1
-- )


-- ###################################################################################################

-- 2. 1月21日以来
,stock_change_raw AS (
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
                ,change_time        
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,change_amount
                        ,change_type
                        ,material_unit_code
                            ,change_time
                        ,ROW_NUMBER() OVER (
                            PARTITION BY id
                            ORDER BY etl_time DESC
                                    ,update_time DESC
                                    ,create_time DESC
                        ) AS rn
                -- FROM    udi.ods_chain_scm_material_change_record_df
                FROM    udi.src_chain_scm_material_change_record_hi_front
                WHERE   hs <= concat('${today}','08') --- 最远到2026-01-22
                AND     hs >= concat('${bizdate}','08') --- 最远到2026-01-21
                AND     change_type IN ('REDUCE_SALE', 'ADD_ORDER_GOODS', 'REDUCE_GOODS_REFUND')
                AND     change_time >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'hh')
                AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
            ) t
    WHERE   rn = 1
)
-- ###################################################################################################

,stock_change AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.change_amount * c.unit_molecule / c.unit_denominator AS change_amount
            ,a.change_type
            ,a.change_time
    FROM    stock_change_raw a
    LEFT JOIN unit_base c
    ON      a.material_code = c.material_code
    AND     a.material_unit_code = c.material_unit_code
)

,daily_sales_base AS (
    SELECT  shop_id
            ,material_code
            ,bday
            ,-1 * SUM(change_amount) AS sales_amount
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,CASE
                            WHEN CAST(SUBSTR(change_time, 12, 2) AS BIGINT) < 8
                                THEN TO_CHAR(DATEADD(TO_DATE(SUBSTR(change_time, 1, 10), 'yyyy-mm-dd'), -1, 'dd'), 'yyyymmdd')
                            ELSE REPLACE(SUBSTR(change_time, 1, 10), '-', '')
                        END AS bday
                        ,change_amount
                FROM    stock_change
                WHERE   change_type = 'REDUCE_SALE'
            ) t
    GROUP BY shop_id
             ,material_code
             ,bday
)

,bp_sales AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            ,a.day_diff
            ,NVL(SUM(b.sales_amount), 0) AS bp_sales
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base b
    ON      a.shop_id = b.shop_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
             ,a.day_diff
             ,a.recommend_date
)

--- 没有数据使用历史存表补值
, daily_sales_base_save as (
    select a.pos_store_id
        , a.material_code
        , a.ds as bday 
        , max(a.sales_amount) as sales_amount
        , max(a.material_group_sales_amount) as sales_amount_group
    from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a  -- 从2026-01-21有数
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    where   a.ds <= GREATEST((SELECT max_sale_end_dt 
                            FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'))
    AND     a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
    group by a.pos_store_id, a.material_code, a.ds 
)

, bp_sale_save AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            ,NVL(sum(b.sales_amount), 0) AS bp_sales_save
            ,NVL(sum(b.sales_amount_group), 0) AS bp_sales_group
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base_save b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
             ,a.recommend_date
)

-- 单日销量
,daily_sales_sum AS (
    SELECT  pos_store_id
            ,material_code
            ,bday
            ,SUM(nvl(sales_amount,0)) as sales_amount
            ,SUM(nvl(sales_amount_group,0)) as sales_amount_group
    FROM    daily_sales_base_save
    GROUP BY pos_store_id
             ,material_code
             ,bday
)

-- 期初库存
, begin_stock as (
    select a.pos_store_id
        , a.material_code
        , max(a.material_group_begin_available_stock) as begin_available_stock_group
        , max(a.begin_available_stock) as begin_available_stock
    from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a -- 从2026-01-21有数
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    where a.ds = '${bizdate}'
    group by a.pos_store_id, a.material_code
)

-- #################################################################################
-- 目标库存、兜底订货量

-- 1. 3月22日后，读ads_check_strategy_log_di
-- ,log_raw AS (
--     SELECT  store_code
--             ,store_name
--             ,material_code
--             ,material_name
--             ,SUBSTR(ds, 1, 8) as ds 
--             ,REPLACE(log_content, 'NaN', 0) AS log_json
--             ,NVL(order_unit_code, '') AS order_unit_code  -- 推荐规格，同 calc_log $.rslt_spec.order_unit_code
--             ,CAST(NVL(target_inventory, '0') AS DOUBLE) AS target_inventory
--     FROM    argo_2.ads_check_strategy_log_di  -- 从2026-03-22有数
--     WHERE   SUBSTR(ds, 1, 8) between TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd') and '${bizdate}'
--     AND     SUBSTR(ds, 9, 2) = '11'   -- 11 点批次
-- )

-- -- dwd_algo_material_recommend_check_df：REPLACE + CONCAT 拼路径 + 两层 GET_JSON_OBJECT
-- ,log_parse AS (
--     SELECT  store_code
--             ,material_code
--             ,material_name
--             ,ds as recommend_dt
--             ,order_unit_code
--             ,target_inventory
--             ,NVL(
--                 GET_JSON_OBJECT(
--                     GET_JSON_OBJECT(log_json, CONCAT("$.", "规格模块"))
--                     ,CONCAT("$.", "规格数量")
--                 )
--                 ,NVL(
--                     GET_JSON_OBJECT(log_json, CONCAT("$.", "规格模块", ".", "规格数量"))
--                     ,0
--                 )
--             ) AS spec_num
--             ,NVL(
--                 GET_JSON_OBJECT(
--                     GET_JSON_OBJECT(log_json, CONCAT("$.", "兜底模块"))
--                     ,CONCAT("$.", "修正订货数")
--                 )
--                 ,NVL(
--                     GET_JSON_OBJECT(log_json, CONCAT("$.", "兜底模块", ".", "修正订货数"))
--                     ,0
--                 )
--             ) AS adjust_num
--     FROM    log_raw
-- )
-- ###############################################################################################
-- 2. 3月22日前，读ads_check_strategy_log_di
-- 2026/3/22 前无 ads_material_recommend_num_di / ads_check_strategy_log_di 时使用
-- 仿 ads_check_strategy_log_di 拼接 log_content，数据源仅核查表 + t3/t4/t5

,log_parse AS (
    SELECT
        t1.store_code,
        t1.material_code,
        t1.material_name,
        SUBSTR(t1.ds, 1, 8) AS recommend_dt,
        NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_unit_code'), '') AS order_unit_code,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.deduct.target_inventory'), '0') AS DOUBLE) AS target_inventory,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec'), '0') AS DOUBLE) AS spec_num,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.hood.new_recommend_num'), '0') AS DOUBLE) AS adjust_num
    FROM argo_2.dwd_material_recommend_num_di t1
    WHERE '${bizdate}' > '20260203'
      AND SUBSTR(t1.ds, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -11, 'dd'),'yyyymmdd') AND '${bizdate}'
      AND SUBSTR(t1.ds, 9, 2) = '11'

    UNION ALL

    SELECT
        t1.store_code,
        t1.material_code,
        t1.material_name,
        SUBSTR(t1.ds, 1, 8) AS recommend_dt,
        NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_unit_code'), '') AS order_unit_code,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.deduct.target_inventory'), '0') AS DOUBLE) AS target_inventory,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec'), '0') AS DOUBLE) AS spec_num,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.hood.new_recommend_num'), '0') AS DOUBLE) AS adjust_num
    FROM alg_prd.ads_material_recommend_num_di t1
    WHERE '${bizdate}' <= '20260203' -- 20260203前新空间无数据，使用alg_prd空间表
      AND SUBSTR(t1.ds, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -11, 'dd'),'yyyymmdd') AND '${bizdate}'
)

-- ###############################################################################################
-- ###############################################################################################

-- 平滑前订货量、兜底
,hook_details AS (
    SELECT  a.store_code
            ,a.material_code
            -- ,a.version
            ,a.recommendnum AS recommendnum_unit
            ,a.recommendunitcode
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec') AS DOUBLE) AS spec_from_log
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.hood.new_recommend_num') AS DOUBLE) AS hood_from_log
            ,LOWER(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.hood.hood_sign')) AS hood_sign
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.fc_inv.beginning_inventory') AS DOUBLE) AS calc_beginning_inventory
            ,ds 
    FROM    argo_2.ads_material_recommend_num_di a      -- 从2025-11-06有数
    WHERE   ds between TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd') and '${bizdate}'
    AND     SUBSTR(a.version, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')  AND '${bizdate}'
    AND     SUBSTR(a.version, 9, 2) = '11'
)

,algo_order AS (
    SELECT  lp.store_code
            ,lp.material_code
            ,lp.material_name
            ,lp.recommend_dt
            ,lp.order_unit_code
            ,h.calc_beginning_inventory
            ,lp.target_inventory
            ,CAST(lp.spec_num AS DOUBLE) * CAST(c.unit_molecule AS DOUBLE) / NULLIF(CAST(c.unit_denominator AS DOUBLE), 0) AS spec_num
            ,CAST(lp.adjust_num AS DOUBLE) * CAST(c.unit_molecule AS DOUBLE) / NULLIF(CAST(c.unit_denominator AS DOUBLE), 0) AS adjust_num
            ,h.spec_from_log
            ,h.hood_from_log
            ,h.hood_sign
            ,h.recommendunitcode
            ,c.unit_denominator
            ,c.unit_molecule
    FROM    latest_recommend_order d 
    LEFT JOIN log_parse lp 
    ON      lp.store_code = d.store_code
    AND     lp.material_code = d.material_code
    AND     lp.recommend_dt = d.recommend_date
    LEFT JOIN hook_details h
    ON      lp.store_code = h.store_code
    AND     lp.material_code = h.material_code
    AND     lp.recommend_dt = h.ds 
    LEFT JOIN unit_base c
    ON      lp.material_code = c.material_code
    AND     COALESCE(lp.order_unit_code, h.recommendunitcode, '') = c.material_unit_code
)

-- 菜品销量
,dish_list_detail_hi AS (
    SELECT a.shop_id,
        b.dish_code,
        SUM(a.quantity) AS total_quantity,
        MAX(a.order_ds) AS max_order_hs
    FROM (SELECT shop_id,
            quantity,
            TO_CHAR(FROM_UNIXTIME(CAST(order_time / 1000 AS BIGINT)),'yyyymmdd') AS order_ds,
            CASE WHEN dish_type IN (1, 3) THEN CONCAT(TRIM(dish_standard_id), '-', TRIM(dish_id), '-', TRIM(shop_id))
                WHEN dish_type = 4 THEN CONCAT(TRIM(dish_id), '-', TRIM(shop_id))
                ELSE '' END AS stand_id
        FROM udi.src_jxc_pos_pro_dish_list_detail_hi
        WHERE hs >= CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'), -7, 'dd'),'yyyymmdd'),'08')
    ) a
    INNER JOIN (SELECT mdm_dish_id, dish_code
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT('cmdm.dim_itm_dish')
          AND dish_unicode IS NOT NULL
    ) b
    ON a.stand_id = b.mdm_dish_id
    GROUP BY a.shop_id,
        b.dish_code
)
,dish_has_sale AS (
    SELECT
        a.pos_store_id,
        a.dish_code,
        MAX(CASE WHEN b.dish_code IS NOT NULL THEN 1 ELSE 0 END) AS has_sale,
        MAX(b.max_order_hs) AS max_order_hs
    FROM (SELECT DISTINCT pos_store_id, dish_code FROM badcase) a
    LEFT JOIN dish_list_detail_hi b
      ON a.pos_store_id = b.shop_id
     AND a.dish_code = b.dish_code
    GROUP BY
        a.pos_store_id,
        a.dish_code
)

-- 优先级
, material_priority as (
    SELECT pos_store_id, dish_code, material_code, min(rn) as rn
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = '${bizdate}'
    group by pos_store_id, dish_code, material_code
)

-------------------------------
-- 4.输出：沽清菜品数、非开货问题沽清菜品数、开货问题沽清菜品数、对应智能开货物料数、推荐订货量、实际订货量、发货量、收货量、销售出库、期初库存
,combine_result AS (
    SELECT  a.adb_time

            , a.store_code
            , a.pos_store_id
            , a.customer_code
            , a.store_name

            , a.dish_code
            , a.dish_name
            , a.is_dish_sale
            , a.dish_sellout_numerator
            , a.create_time
            , a.cancle_time
            , a.reason_level_1
            , a.reason_level_2 
        
            , a.order_issue_flag
            , a.material_code
            , nvl(a.material_name, k.material_name) as material_name
            , a.material_group_id
            , a.material_group_sellout_numerator
            , a.sellout_dish
            , a.material_sellout_numerator 
            , a.replace_sellout_numerator
            ,CAST(NVL(d.leading_time, 1) AS BIGINT) as leading_time
            ,b.open_goods

            ,d.recommend_date
            ,d.sale_start_dt
            ,d.sale_end_dt
            ,d.day_diff

            ,c.order_date
            ,c.est_receive_dt

            ,d.recommendnum
            ,d.forecast_after_tomorrow
            ,c.org_order_qty
            ,c.real_order_qty
            ,c.is_order_cancel
            ,c.received_qty_until_bizdate

            ,h.begin_available_stock
            ,h.begin_available_stock_group
            ,j.sales_amount 
            ,j.sales_amount_group
            ,f.bp_sales
            ,i.bp_sales_save 
            ,i.bp_sales_group 
            ,e.bp_forecast

            ,NVL(g.replace_recommendnum,NVL(d.recommendnum,0)) AS replace_recommendnum -- 没有可替换物料，使用物料本身的推荐量
            ,NVL(g.replace_recommend_cnt,CASE WHEN d.recommend_date is not null then 1 else 0 end) AS replace_recommend_cnt  -- 没有可替换物料，判断物料本身是否开货
            ,k.order_unit_code
            ,k.target_inventory
            ,k.calc_beginning_inventory
            ,k.spec_num
            ,k.adjust_num
            ,k.spec_from_log
            ,k.hood_from_log
            ,k.hood_sign

            ,k.recommendunitcode
            ,k.unit_denominator
            ,k.unit_molecule

            ,d.is_status -- 0，3正常开货，1，2异常
            ,nvl(l.has_sale,0) as has_sale -- 近7天是否销售
            ,CAST(m.rn AS BIGINT) as rn -- 开货优先级

    FROM    badcase a
    LEFT JOIN open_goods_shop_material b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
    LEFT JOIN latest_recommend_order d
    ON      a.pos_store_id = d.shop_id
    AND     a.material_code = d.material_code
    LEFT JOIN last_order c
    ON      a.customer_code = c.customer_code
    AND     a.material_code = c.sap_product_code
    AND     d.recommend_date = c.order_date
    LEFT JOIN forecast e
    ON      d.recommend_date = e.recommend_date
    AND     d.shop_id = e.shop_id
    AND     d.material_code = e.material_code
    LEFT JOIN bp_sales f
    ON      d.shop_id = f.shop_id
    AND     d.material_code = f.material_code
    AND     d.sale_start_dt = f.start_dt
    AND     d.sale_end_dt = f.end_dt
    LEFT JOIN bp_sale_save i 
    ON      d.shop_id = i.shop_id 
    AND     d.material_code = i.material_code
    AND     d.sale_start_dt = i.start_dt
    AND     d.sale_end_dt = i.end_dt   
    LEFT JOIN replace_recommend g
    ON      a.pos_store_id = g.shop_id
    AND     a.material_group_id = g.material_group_id
    -- AND     d.recommend_date = g.recommend_date
    LEFT JOIN begin_stock h 
    ON      a.pos_store_id = h.pos_store_id
    AND     a.material_code = h.material_code
    LEFT JOIN daily_sales_sum j 
    ON      a.pos_store_id = j.pos_store_id
    AND     a.material_code = j.material_code
    AND     a.adb_time = j.bday 
    LEFT JOIN algo_order k
    ON      d.store_code = k.store_code
    AND     d.material_code = k.material_code
    AND     d.recommend_date = k.recommend_dt  
    LEFT JOIN dish_has_sale l 
    ON      a.pos_store_id = l.pos_store_id
    AND     a.dish_code = l.dish_code
    LEFT JOIN material_priority m 
    ON      a.pos_store_id = m.pos_store_id
    AND     a.dish_code = m.dish_code   
    AND     a.material_code = m.material_code
)

-- 落表前去重
,combine_result_dedup AS (
    SELECT  *
    FROM    (
                SELECT  *
                        ,ROW_NUMBER() OVER (
                            PARTITION BY pos_store_id, dish_code, material_code
                            ORDER BY reason_level_2 DESC   -- 优先保留有归因原因的行
                        ) AS rnk
                FROM    combine_result
            ) t
    WHERE   rnk = 1
)

-- INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df PARTITION(ds='${bizdate}')
SELECT * EXCEPT(rnk)
FROM   combine_result_dedup
;

-- select * from argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
-- where ds = '${bizdate}'
-- -- and target_inventory is null and recommend_date is not null 
-- ;

-- select ds, sum(case when order_date is not null then 1 else 0 end) as order_dates, sum(case when recommend_date is not null then 1 else 0 end) as recommend_dates ,
-- sum(case when target_inventory >0 then 1 else 0 end) as target_inventories, sum(case when pos_store_id is null then 1 else 0 end) as no_shop_ids, sum(order_issue_flag) as order_issue, count(1) as cnt,
-- sum(case when material_group_id is not null then 1 else 0 end) as material_group_ids
-- from argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
-- where ds>='${bizdate}'
-- GROUP BY ds 
-- order by ds 


-- DROP TABLE IF EXISTS argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df (
--     adb_time                            STRING COMMENT '归因日期',
--     store_code                          STRING COMMENT '门店编码',
--     pos_store_id                        STRING COMMENT 'POS门店ID',
--     customer_code                       STRING COMMENT '客户编码',
--     store_name                          STRING COMMENT '门店名称',
--     dish_code                           STRING COMMENT '菜品编码',
--     dish_name                           STRING COMMENT '菜品名称',
--     is_dish_sale                        BIGINT COMMENT '菜品是否可售',
--     dish_sellout_numerator              BIGINT COMMENT '菜品沽清分子',
--     create_time                         STRING COMMENT '沽清创建时间',
--     cancle_time                         STRING COMMENT '沽清取消时间',
--     reason_level_1                      STRING COMMENT '沽清一级原因',
--     reason_level_2                      STRING COMMENT '沽清二级原因',
--     order_issue_flag                    BIGINT COMMENT '是否进入物料缺货归因',
--     material_code                       STRING COMMENT '物料编码',
--     material_name                       STRING COMMENT '物料名称',
--     material_group_id                   STRING COMMENT '替换物料组ID',
--     material_group_sellout_numerator    DOUBLE COMMENT '物料组缺货分子',
--     sellout_dish                        STRING COMMENT '缺货菜品',
--     material_sellout_numerator          DOUBLE COMMENT '物料缺货分子',
--     replace_sellout_numerator           DOUBLE COMMENT '替换物料组缺货分子',
--     leading_time                        BIGINT COMMENT '到货周期',
--     open_goods                          BIGINT COMMENT '门店物料开货配置标识',
--     recommend_date                      STRING COMMENT '推荐日期',
--     sale_start_dt                       STRING COMMENT '售卖开始日期',
--     sale_end_dt                         STRING COMMENT '售卖结束日期',
--     day_diff                            STRING COMMENT '订货周期day_diff',
--     order_date                          STRING COMMENT '订货日期',
--     est_receive_dt                      STRING COMMENT '预计到货日期',
--     recommendnum                        DOUBLE COMMENT '算法推荐开货量',
--     forecast_after_tomorrow             STRING COMMENT '后日预测',
--     org_order_qty                       DOUBLE COMMENT '原始下单量-基础单位',
--     real_order_qty                      DOUBLE COMMENT '实际发货量-基础单位',
--     is_order_cancel                     BIGINT COMMENT '订单是否取消',
--     received_qty_until_bizdate          DOUBLE COMMENT '截至业务日签收量-基础单位',
--     begin_available_stock               DOUBLE COMMENT '期初库存',
--     begin_available_stock_group         DOUBLE COMMENT '物料组期初库存',
--     sales_amount                        DOUBLE COMMENT '单日实际销量',
--     sales_amount_group                  DOUBLE COMMENT '物料组单日实际销量',
--     bp_sales                            DOUBLE COMMENT 'BP窗口实际销量',
--     bp_sales_save                       DOUBLE COMMENT '历史存表BP窗口实际销量',
--     bp_sales_group                      DOUBLE COMMENT '物料组BP窗口实际销量',
--     bp_forecast                         DOUBLE COMMENT 'BP窗口预测销量',
--     replace_recommendnum                DOUBLE COMMENT '替换物料组推荐开货量合计',
--     replace_recommend_cnt               BIGINT COMMENT '替换物料组推荐物料数',
--     order_unit_code                     STRING COMMENT '订货单位编码',
--     target_inventory                    DOUBLE COMMENT '目标库存',
--     calc_beginning_inventory            DOUBLE COMMENT '算法预测期初库存',
--     spec_num                            DOUBLE COMMENT '规格数量-基础单位',
--     adjust_num                          DOUBLE COMMENT '修正订货数-基础单位',
--     spec_from_log                       DOUBLE COMMENT 'calc_log规格结果',
--     hood_from_log                       DOUBLE COMMENT 'calc_log兜底结果',
--     hood_sign                           STRING COMMENT '兜底标识',
--     recommendunitcode                   STRING COMMENT '推荐单位编码',
--     unit_denominator                    DOUBLE COMMENT '单位换算分母',
--     unit_molecule                       DOUBLE COMMENT '单位换算分子'
-- )
-- COMMENT '门店物料缺货归因预处理表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );





;

-- WITH reason_stat AS (
--     SELECT
--         ds,
--         reason_level_1,
--         COUNT(*) AS reason_cnt
--     FROM alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di
--     WHERE ds >= '${bizdate}'
--       AND adb_time = ds
--     GROUP BY
--         ds,
--         reason_level_1
-- )

-- SELECT
--     ds,
--     SUM(CASE WHEN reason_level_1 = '门店问题' THEN reason_cnt ELSE 0 END) AS reason_level_1_algo_low_cnt,
--     SUM(CASE WHEN reason_level_1 = '正向销售波动' THEN reason_cnt ELSE 0 END) AS reason_level_1_biz_down_cnt,
--     SUM(CASE WHEN reason_level_1 = '日清菜品' THEN reason_cnt ELSE 0 END) AS reason_level_1_logistics_cnt,
--     SUM(CASE WHEN reason_level_1 = '售完下架' THEN reason_cnt ELSE 0 END) AS reason_level_1_no_order_cnt,
--     SUM(CASE WHEN reason_level_1 = '其他' THEN reason_cnt ELSE 0 END) AS reason_level_1_default_low_cnt
-- FROM reason_stat
-- GROUP BY ds
-- ORDER BY ds;




-- select ds
-- , sum(case when order_date is not null then 1 else 0 end) as order_dates
-- , sum(case when recommend_date is not null then 1 else 0 end) as recommend_dates 
-- , sum(case when target_inventory >0 then 1 else 0 end) as target_inventories
-- , sum(case when pos_store_id is null then 1 else 0 end) as no_shop_ids
-- , sum(order_issue_flag) as order_issue
-- , sum(case when material_group_id is not null then 1 else 0 end) as material_group_ids
-- , sum(replace_sellout_numerator) as replace_sellout_numerator
-- , sum(material_group_sellout_numerator) as material_group_sellout_numerator
-- , count(1) as total_cnt
-- , sum(case when begin_available_stock_group-sales_amount_group <=0 then 1 else 0 end) as negatives
-- from argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
-- where ds>='${bizdate}'
-- GROUP BY ds 
-- order by ds 




-- select sum(is_dish_sale) as is_dish_sale
--     , sum(dish_sellout_numerator) as dish_sellout_numerator
--     , sum(material_sellout_numerator) as material_group_sellout_numerator -- 菜品bom中有多少个物料组缺货
--     , count(1) as cnt 
--     , sum(dish_sellout_numerator)/count(1) as dish_pct
--     , sum(material_sellout_numerator)/count(1) as material_pct
--     , biz_date 
-- from argo_2_dev.dwd_jxc_store_dish_data_base_df  -- 从2026-01-21开始有数
-- where ds >= '${bizdate}'
-- group by biz_date