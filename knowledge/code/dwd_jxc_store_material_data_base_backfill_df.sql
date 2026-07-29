--@exclude_input=argo_2_dev.src_feishu_store_material_expire_df
--@exclude_input=argo_2.deal_receive_order
--@exclude_input=argo_2.basics
--@exclude_input=argo_2.sku_base
--@exclude_input=argo_2.earliest_date
--@exclude_input=argo_2.store_area
--@exclude_input=argo_2.replace_material_sellout_base
--@exclude_input=argo_2.store_org_raw
--@exclude_input=argo_2.store_latest_price
--@exclude_input=argo_2.last_order_record
--@exclude_input=argo_2.shop_material_cover_base
--@exclude_input=argo_2.material_group_base
--@exclude_input=argo_2.bp
--@exclude_input=argo_2.replace_material_sellout
--@exclude_input=argo_2.sell_out_dish_material
--@exclude_input=argo_2.reduce_sale
--@exclude_input=argo_2.begin_stock_all_index
--@exclude_input=argo_2.mat_price
--@exclude_input=argo_2.forecast_t1
--@exclude_input=argo_2.store_org
--@exclude_input=argo_2.add_order_goods
--@exclude_input=argo_2.combine_result
--@exclude_input=argo_2.sellout_store_dish
--@exclude_input=argo_2.begin_stock_raw
--@exclude_input=argo_2.dish_status
--@exclude_input=argo_2.stock_change
--@exclude_input=argo_2.wastage_materials
--@exclude_input=argo_2.dish_sellout
--@exclude_input=argo_2.forecast_t2
--@exclude_input=argo_2.unit_base
--@exclude_input=argo_2.begin_stock
--@exclude_input=argo_2.mid_store
--@exclude_input=argo_2.overdue_loss
--@exclude_input=argo_2.dish_base
--@exclude_input=argo_2.stock_change_raw
--@exclude_input=argo_2.combine_result_dedup
--@exclude_input=argo_2.reduce_goods_refund
--@exclude_input=argo_2.leadtime
--@exclude_input=argo_2.borrow_inventory
--@exclude_input=argo_2.stock_material_base
--@exclude_input=argo_2.order_base
--@exclude_input=argo_2.dish_sale
--@exclude_input=argo_2.store_material_dim
--@exclude_input=argo_2.sellout_dish_classify
--@exclude_input=argo_2.recommend_check_latest
--@exclude_input=argo_2.replace_material
--@exclude_input=argo_2.forecast_base
--@exclude_input=argo_2.order_daily_base
--@exclude_input=argo_2.ship_order_base
--@exclude_input=argo_2.material_information
--@exclude_input=argo_2.recommend_order_base
--@exclude_input=argo_2.dwd_jxc_store_material_data_base_df
--@exclude_input=argo_2.src_seal_stock_scm_inventory_day_di
--@exclude_input=udi.src_chain_scm_material_change_record_hi
--@exclude_input=argo_2.dwd_jxc_order_sale_stock_all_index_df
--@exclude_input=argo_2_dev.src_feishu_store_material_borrow_df
--@exclude_input=argo_2.src_feishu_store_material_manage_df
--@exclude_input=alg_prd.ads_algo_material_inventory_turnover_analysis_di
--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=udi.src_chain_scm_material_change_record_hi_front
--@exclude_input=argo_2.dws_algo_day_diff_df
--@exclude_input=alg_prd.ads_dish_material_de_time_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.dwd_algo_seal_stock_all_index_df
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=argo_2.dwd_algo_material_recommend_check_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.dwd_stock_goods_inventory_snapshot_di
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2_dev.dwd_jxc_order_store_material_price_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-19 11:06:18
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：门店物料库存归因明细 (历史回刷)
--加工逻辑：参数：${bizdate} 业务日 yyyymmdd；${bizdatehh} 库存快照分区（通常为当日小时，如 yyyymmddhh）
-- 前置任务：指标归因/dwd_jxc_order_base.sql（每日产出 argo_2_dev.dwd_jxc_store_material_data_base_df
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH store_org_raw AS 
(
    SELECT  DISTINCT customer_code
            ,pos_store_id
            ,store_code
            ,store_name
            ,prov_name
            ,city_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = CONCAT('${bizdate}','11')
    AND     customer_code IS NOT NULL
    AND     pos_store_id IS NOT NULL
    AND     store_code IS NOT NULL
)
,mid_store AS 
(
    SELECT  DISTINCT store_name
            ,REPLACE(take_date,'-','') AS take_date
    FROM    argo_2.src_feishu_argo_mid_store_df
    WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
    AND     flag = '是'
    AND     REPLACE(take_date,'-','') <= '${bizdate}'
)
,store_org AS 
(
    SELECT  a.customer_code
            ,a.pos_store_id
            ,a.store_code
            ,a.prov_name
            ,a.city_name
            ,CASE   WHEN b.take_date IS NULL THEN 0
                    ELSE 1
            END AS mid_store_flag
    FROM    store_org_raw a
    LEFT JOIN mid_store b
    ON      a.store_name = b.store_name
)
,shop_material_cover_base AS 
(
    SELECT  a.customer_code
            ,b.material_code
            ,1 AS is_cover
    FROM    store_org a
    INNER JOIN  (
                    SELECT  DISTINCT pos_store_id
                            ,material_code
                    FROM    argo_2.dwd_jxc_scm_store_material_order_freq_hf
                    WHERE   ds = CONCAT('${bizdate}','11')
                ) b
    ON      a.pos_store_id = b.pos_store_id
) -- 0.当日门店可售菜品对应货物底表
,dish_status AS 
(
    SELECT  material_code
            ,dish_unicode
            ,pos_store_id
    FROM    argo_2.dwd_dish_status_df
    WHERE   ds = '${bizdate}'
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
)
,dish_sale AS 
(
    SELECT  DISTINCT pos_store_id
            ,material_code
            ,1 AS is_sale_dish
    FROM    dish_status
)
,dish_base AS 
(
    SELECT  DISTINCT dish_code
            ,dish_unicode
    FROM    cmdm.dim_itm_dish
    WHERE   ds = '${bizdate}'
    AND     dish_unicode IS NOT NULL
)
,wastage_materials AS 
(
    SELECT  DISTINCT material_code
            ,1 AS wastage_material_flag
    FROM    argo_2.src_scm_material_configuration_item_df
    WHERE   ds = CONCAT('${bizdate}','11')
    AND     dr = 'N'
    AND     config_type = 'LABEL'
    AND     config_value = 'WASTAGE'
) --- 门店价格(最新有记录的价格)
,store_latest_price AS 
(
    SELECT  customer_code
            ,material_code
            ,city_code
            ,price AS store_price
            ,base_unit_price
            ,create_time
    FROM    (
                SELECT  customer_code
                        ,material_code
                        ,city_code
                        ,price
                        ,base_unit_price
                        ,create_time
                        ,ds
                        ,ROW_NUMBER() OVER (PARTITION BY customer_code,material_code ORDER BY create_time DESC,ds DESC ) AS rn
                FROM    order_daily_base
                WHERE   price IS NOT NULL
                AND     base_unit_price IS NOT NULL
            ) t
    WHERE   rn = 1
) --- 物料价格
,mat_price AS 
(
    SELECT  material_code
            ,city_code
            ,AVG(store_price) AS material_price
            ,AVG(base_unit_price) AS material_base_unit_price
    FROM    store_latest_price
    WHERE   city_code IS NOT NULL
    GROUP BY material_code
             ,city_code
)
,store_area AS 
(
    SELECT  DISTINCT b.customer_code
            ,a.area
            ,b.pos_store_id
            ,b.prov_name
            ,b.city_name
            ,b.mid_store_flag
    FROM    store_org b
    LEFT JOIN   (
                    SELECT  *
                    FROM    udi.ods_chain_scm_white_shop_list_receive_df
                    WHERE   ds = '${bizdate}'
                ) a
    ON      a.customer_code = b.customer_code
    AND     a.shop_id = b.pos_store_id
) -- 1. 读取近30天日维度订单轻表，重算近30天最新门店价和区域均价
-- ,order_daily_base AS (
--     SELECT
--         customer_code,
--         store_code,
--         store_name,
--         pos_store_id,
--         city_code,
--         city_name,
--         material_code,
--         price,
--         base_unit_price,
--         unit_no,
--         create_time,
--         ds
--     FROM argo_2_dev.dwd_jxc_order_store_material_price_df
--     WHERE ds = greatest('20260502', '${bizdate}') --- 最早数据为2026-05-02
--       AND store_code IS NOT NULL 
--       AND material_code IS NOT NULL
--       AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') < '${bizdate}'
--         AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'),-30,'dd'),'yyyymmdd')
-- )
,order_daily_base AS 
(
    SELECT  customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,city_code
            ,city_name
            ,material_code
            ,price
            ,base_unit_price
            ,create_time
            ,ds
            ,unit_no
    FROM    argo_2_dev.dwd_jxc_order_store_material_price_df
    WHERE   ds >= GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd'),'20260502')
    AND     ds <= GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd'),'20260502')
    AND     store_code IS NOT NULL
    AND     material_code IS NOT NULL
) --- 取最新一条订货记录
,last_order_record AS 
(
    SELECT  customer_code
            ,pos_store_id
            ,store_code
            ,store_name
            ,material_code
            ,city_code
            ,price AS store_price
            ,base_unit_price
            ,create_time
            ,unit_no
    FROM    (
                SELECT  customer_code
                        ,pos_store_id
                        ,store_code
                        ,store_name
                        ,material_code
                        ,city_code
                        ,price
                        ,base_unit_price
                        ,create_time
                        ,ds
                        ,unit_no
                        ,ROW_NUMBER() OVER (PARTITION BY customer_code,pos_store_id,material_code ORDER BY create_time DESC,ds DESC ) AS rn
                FROM    order_daily_base
            ) t
    WHERE   rn = 1
)
,unit_base AS 
(
    SELECT  DISTINCT material_code
            ,material_unit_code
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE   ds = '${bizdate}'
)
,stock_material_base AS 
(
    SELECT  DISTINCT odb.store_code
            ,odb.pos_store_id
            ,customer_code
            ,odb.material_code
            ,ub.material_base_unit_code
            ,ub.material_base_unit_name
            ,odb.unit_no
            ,ub.unit_molecule
            ,ub.unit_denominator
    FROM    order_daily_base odb
    LEFT JOIN unit_base ub
    ON      odb.material_code = ub.material_code
    AND     odb.unit_no = ub.material_unit_code
)
,store_material_dim AS 
(
    SELECT  customer_code
            ,MAX(store_name) AS store_name
            ,material_code
            ,MAX(city_code) AS city_code -- ,MAX(city_name) AS city_name
    FROM    order_daily_base
    GROUP BY customer_code
             ,material_code
)
,order_base AS 
(
    SELECT  sm.customer_code
            ,sm.material_code
            ,sm.store_name
            ,sm.city_code -- ,sm.city_name
            ,sp.store_price
            ,mp.material_price
            ,NVL(sp.store_price,mp.material_price) AS adjust_price
            ,NVL(sp.base_unit_price,mp.material_base_unit_price) AS unit_price
    FROM    store_material_dim sm
    LEFT JOIN store_latest_price sp
    ON      sm.customer_code = sp.customer_code
    AND     sm.material_code = sp.material_code
    LEFT JOIN mat_price mp
    ON      sm.material_code = mp.material_code
    AND     sm.city_code = mp.city_code
) -- 2. 替换物料组
,material_group_base AS 
(
    SELECT  DISTINCT material_code
            ,material_name
            ,material_group_id
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = CONCAT('${bizdate}','11')
    AND     dr = 'N'
)
,replace_material AS 
(
    SELECT  a.material_code
            ,a.material_group_id
            ,CASE   WHEN MAX(b.material_code) IS NULL THEN a.material_name
                    ELSE CONCAT_WS(',',COLLECT_LIST(b.material_name))
            END AS replace_material_names
            ,CASE   WHEN MAX(b.material_code) IS NULL THEN a.material_code
                    ELSE CONCAT_WS(',',COLLECT_LIST(b.material_code))
            END AS replace_materials
    FROM    material_group_base a
    LEFT JOIN material_group_base b
    ON      a.material_group_id = b.material_group_id
    AND     a.material_code <> b.material_code
    AND     a.material_group_id IS NOT NULL
    GROUP BY a.material_code
             ,a.material_group_id
             ,a.material_name
) -- 3. 期初库存（快照分区 bizdate08，snapshot只保留最近60天的分区，60天前取其他数据源）
-- #############################################################################
-- -- 1. 日期在最近30天：
-- ,begin_stock_raw AS (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,available_stock
--             ,change_time AS last_stock_change_time
--             ,material_unit_code
--             ,material_unit_name
--             ,pos_store_id
--             ,material_name
--     FROM    (
--                 SELECT  material_code
--                         ,surplus_available_stock
--                         ,available_stock
--                         ,change_time
--                         ,material_unit_code
--                         ,material_unit_name
--                         ,pos_store_id
--                         ,material_name
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY pos_store_id, material_code
--                             ORDER BY change_time DESC
--                         ) AS rn
--                 FROM    argo_2.dwd_stock_goods_inventory_snapshot_di
--                 WHERE   ds = CONCAT('${bizdate}', '08')
--                 AND     pos_store_id IS NOT NULL
--                 AND NOT ('${bizdate}' >= '20260615' AND material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月19后脏数据过滤
--             ) t
--     WHERE   rn = 1
-- )
-- --应签未签订单
-- ,deal_receive_order AS (
--     SELECT 
--         a.customer_code,
--         b.sap_product_code,
--         CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator, 0)) AS DOUBLE) AS deal_receive_order_nums,
--         d.pos_store_id
--     FROM (
--         SELECT  
--             order_code,
--             customer_code,
--             TO_CHAR(create_time, 'yyyymmdd') AS order_data,
--             receiver_time,
--             delivery_date
--         FROM udi.ods_supc_gyl_t_hi_order_hh_df   --- 保留最近30天
--         WHERE ds = '${bizdate}'
--             AND hh = '11'
--             AND order_status IN ('process') 
--             AND TO_CHAR(delivery_date, 'yyyymmdd') < '${bizdate}'
--     ) a
--     INNER JOIN (
--         SELECT  
--             order_code,
--             sap_product_code,
--             NVL(real_ship_num, order_num) AS real_ship_num,
--             unit_no          
--         FROM udi.ods_supc_gyl_t_hi_order_item_hh_df --- 保留最近30天
--         WHERE ds = '${bizdate}'
--             AND hh = '23'
--             AND item_status IN ('ready', 'delivery', 'init', 'receipt')
--     ) b 
--         ON a.order_code = b.order_code
--     INNER JOIN unit_base c 
--         ON b.sap_product_code = c.material_code 
--         AND b.unit_no = c.material_unit_code
--     LEFT JOIN (
--         SELECT customer_code, pos_store_id FROM store_org
--     ) d
--         ON a.customer_code = d.customer_code
--     GROUP BY a.customer_code, b.sap_product_code, d.pos_store_id
-- )
-- ,begin_stock AS (
--     SELECT
--         bsr.material_code,
--         bsr.surplus_available_stock,
--         NVL(bsr.surplus_available_stock, 0) + NVL(dro.deal_receive_order_nums, 0) AS begin_available_stock,
--         bsr.last_stock_change_time,
--         bsr.material_unit_code,
--         bsr.material_unit_name,
--         bsr.pos_store_id,
--         bsr.material_name
--     FROM begin_stock_raw bsr
--     LEFT JOIN deal_receive_order dro
--         ON bsr.pos_store_id = dro.pos_store_id
--        AND bsr.material_code = dro.sap_product_code
-- )
-- #############################################################################
-- 2. 日期在最近30-60天（需要补齐应签未签）：
-- ,begin_stock_raw AS 
-- (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,available_stock
--             ,change_time AS last_stock_change_time
--             ,material_unit_code
--             ,material_unit_name
--             ,pos_store_id
--             ,material_name
--     FROM    (
--                 SELECT  material_code
--                         ,surplus_available_stock
--                         ,available_stock
--                         ,change_time
--                         ,material_unit_code
--                         ,material_unit_name
--                         ,pos_store_id
--                         ,material_name
--                         ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code ORDER BY change_time DESC ) AS rn
--                 FROM    argo_2.dwd_stock_goods_inventory_snapshot_di
--                 WHERE   ds = CONCAT('${bizdate}','08')
--                 AND     pos_store_id IS NOT NULL
--                 AND     NOT (
--                             '${bizdate}' >= '20260615'
--                             AND     material_code IN (4064474,4065828,3729159)
--                             AND     surplus_available_stock < -4000000
--                 ) -- 6月19后脏数据过滤
--             ) t
--     WHERE   rn = 1
-- )
-- ,begin_stock_all_index AS 
-- (
--     SELECT  material_code
--             ,inventory
--             ,shop_id AS pos_store_id
--     FROM    argo_2.dwd_jxc_order_sale_stock_all_index_df
--     WHERE   ds = ${bizdate}
-- )
-- ,begin_stock AS 
-- (
--     SELECT  bsr.material_code
--             ,bsr.surplus_available_stock
--             ,bsai.inventory AS begin_available_stock_all_index
--             ,NVL(GREATEST(bsr.surplus_available_stock,NVL(bsai.inventory,0)),0) AS begin_available_stock
--             ,bsr.last_stock_change_time
--             ,bsr.material_unit_code
--             ,bsr.material_unit_name
--             ,bsr.pos_store_id
--             ,bsr.material_name
--     FROM    begin_stock_raw bsr
--     LEFT JOIN begin_stock_all_index bsai
--     ON      bsr.pos_store_id = bsai.pos_store_id
--     AND     bsr.material_code = bsai.material_code
-- ) 


-- #############################################################################
-- 3. 期初库存取all_index，日期早于最近60天：（数据量明显减少）

-- )
,table1 as (
    SELECT
        shop_id,
        shop_code,
        material_code,
        material_name,
        material_unit,
        material_unit_code,
        change_time,
        surplus_available_stock,
        refund_lock_inventory,
        seal_order_lock_inventory,
        ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
    FROM udi.src_chain_scm_material_change_record_hi
    WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
        and   -- 等于业务日期，其实是最新数据
        create_time< TO_DATE(concat('${bizdate}','08'), 'yyyymmddhh')  -- 必须小于小时快照
        AND NOT ('${bizdate}' >= '20260615' AND material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月19后脏数据过滤
        ORDER BY id DESC 
)
,
table2 as (
    SELECT shop_code,shop_id,material_code,surplus_available_stock,refund_lock_inventory, 
        seal_order_lock_inventory,change_time,material_unit_code,material_name,material_unit
    from table1 
    where rn=1
),
table3 as (
    select * 
    from argo_2.src_seal_stock_scm_inventory_day_di 
    WHERE ds=${bizdate}
)
,inventory_snapshot as (
select shop_code,material_code,surplus_available_stock,
    round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
    'change_recode' as source,change_time,material_unit_code,shop_id,material_name,material_unit 
from table2
union 
select shop_code,material_code,surplus_available_stock,available_stock,'inventory' as source,
    update_time as change_time,material_unit_code,shop_id,  material_name,material_unit 
from table3 a 
WHERE not EXISTS (
    SELECT 1 from table2 b where a.shop_id=b.shop_id and a.material_code=b.material_code
)
)
,begin_stock_raw AS (
    SELECT  material_code
            ,surplus_available_stock
            ,available_stock
            ,change_time AS last_stock_change_time
            ,material_unit_code
            ,material_unit_name
            ,pos_store_id
            ,material_name
    FROM    (
                SELECT  material_code
                        ,surplus_available_stock
                        ,available_stock
                        ,change_time
                        ,material_unit_code
                        ,material_unit as material_unit_name
                        ,shop_id as pos_store_id
                        ,material_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY shop_id, material_code
                            ORDER BY change_time DESC
                        ) AS rn
                FROM    inventory_snapshot
                WHERE   shop_id IS NOT NULL
            ) t
    WHERE   rn = 1
)
,begin_stock_all_index AS (
    select material_code
            , inventory
            , shop_id as pos_store_id 
    from argo_2.dwd_jxc_order_sale_stock_all_index_df
    where ds = ${bizdate}
)
,begin_stock AS (
    SELECT
        bsr.material_code,
        bsr.surplus_available_stock,
        bsai.inventory as begin_available_stock_all_index, 
        NVL(GREATEST(bsr.surplus_available_stock, NVL(bsai.inventory,0)),0) AS begin_available_stock,
        bsr.last_stock_change_time,
        bsr.material_unit_code,
        bsr.material_unit_name,
        bsr.pos_store_id,
        bsr.material_name
    FROM begin_stock_raw bsr
    LEFT JOIN begin_stock_all_index bsai
        ON bsr.pos_store_id = bsai.pos_store_id
       AND bsr.material_code = bsai.material_code
)
-- #############################################################################
-- 4. 昨日库存变更汇总（变更表分区 = bizdate，ods只保留最近8天数据,src从2026-01-21开始）
,stock_change_raw AS 
(
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,change_amount
                        ,change_type
                        ,material_unit_code
                        ,ROW_NUMBER() OVER (PARTITION BY id ORDER BY etl_time DESC,update_time DESC,create_time DESC ) AS rn -- FROM    udi.ods_chain_scm_material_change_record_df
                FROM    udi.src_chain_scm_material_change_record_hi_front
                WHERE   hs <= CONCAT('${today}','08') --- 最远到2026-01-22
                AND     hs >= CONCAT('${bizdate}','08') --- 最远到2026-01-21
                AND     change_type IN ('REDUCE_SALE','ADD_ORDER_GOODS','REDUCE_GOODS_REFUND')
                AND     change_time >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh')
                AND     change_time < DATEADD(TO_DATE('${today}','yyyymmdd'),8,'hh')
                AND     NOT (
                            '${bizdate}' >= '20260615'
                            AND     material_code IN (4064474,4065828,3729159)
                            AND     change_amount < -4000000
                ) -- 6月15后脏数据过滤
            ) t
    WHERE   rn = 1
)
,stock_change AS 
(
    SELECT  a.shop_id
            ,a.material_code
            ,a.change_amount * c.unit_molecule / c.unit_denominator AS change_amount
            ,a.change_type
    FROM    stock_change_raw a
    LEFT JOIN unit_base c
    ON      a.material_code = c.material_code
    AND     a.material_unit_code = c.material_unit_code
)
,reduce_sale AS 
(
    SELECT  shop_id
            ,material_code
            ,-1 * SUM(change_amount) AS sales_amount
    FROM    stock_change
    WHERE   change_type = 'REDUCE_SALE'
    GROUP BY shop_id
             ,material_code
)
,add_order_goods AS 
(
    SELECT  shop_id
            ,material_code
            ,SUM(change_amount) AS receive_amount
    FROM    stock_change
    WHERE   change_type = 'ADD_ORDER_GOODS'
    GROUP BY shop_id
             ,material_code
) -- ,reduce_goods_refund AS (
--     SELECT  shop_id
--             ,material_code
--             ,SUM(change_amount) AS return_amount
--     FROM    stock_change
--     WHERE   change_type = 'REDUCE_GOODS_REFUND'
--     GROUP BY shop_id
--              ,material_code
-- )
-- 退货
,return_raw AS 
(
    SELECT  id
            ,product_name
            ,return_status
            ,apply_code
            ,return_num
            ,customer_code
            ,create_time
            ,last_modifier_time
            ,unit_name
            ,sap_product_code
            ,unit_code
            ,price
            ,hs
    FROM    udi.src_supc_gyl_t_hi_return_order_item_hi
    WHERE   hs >= CONCAT('${bizdate}','08')
    AND     hs <= CONCAT('${today}','08')
)
,return_dedup AS 
(
    SELECT  id
            ,return_status
            ,apply_code
            ,return_num
            ,customer_code
            ,create_time
            ,last_modifier_time
            ,unit_name
            ,sap_product_code
            ,unit_code
            ,price
            ,hs
    FROM    (
                SELECT  *
                        ,ROW_NUMBER() OVER (PARTITION BY id,apply_code,customer_code,sap_product_code ORDER BY hs DESC,last_modifier_time DESC ) AS rn
                FROM    return_raw
            ) t
    WHERE   rn = 1
)
,store_material_return_raw AS 
(
    SELECT  rd.return_num
            ,NVL(rd.return_num,0) * NVL(ub.unit_molecule,1) / NVL(ub.unit_denominator,1) AS return_num_base_unit
            ,customer_code
            ,unit_name
            ,sap_product_code
            ,unit_code
            ,price
            ,return_status
    FROM    return_dedup rd
    LEFT JOIN unit_base ub
    ON      rd.sap_product_code = ub.material_code
    AND     rd.unit_code = ub.material_unit_code
)
,store_material_return_sum AS 
(
    SELECT  customer_code
            ,sap_product_code
            ,SUM(NVL(return_num,0)) AS return_num
            ,SUM(NVL(return_num_base_unit,0)) AS return_num_base_unit
            ,AVG(price) AS return_price
            ,SUM(NVL(return_num * price,0)) AS return_money
    FROM    store_material_return_raw
    WHERE   return_status <> 'cancel'
    GROUP BY customer_code
             ,sap_product_code
) -- 5. 菜品售罄（售罄表分区 = bizdate）
,sellout_store_dish AS 
(
    SELECT  data_time
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,create_time
            ,cancle_time
    FROM    uds.ads_itm_sell_out_increase_di
    WHERE   ds = '${bizdate}'
    AND     TO_CHAR(create_time,'yyyymmddhh') >= CONCAT('${bizdate}','08')
    AND     TO_CHAR(create_time,'yyyymmddhh') < CONCAT('${today}','08')
    AND     buss_status_descr = '营业'
)
,sellout_dish_classify AS 
(
    SELECT  s.data_time
            ,s.store_code
            ,s.store_name
            ,s.dish_name
            ,s.dish_code
            ,s.create_time
            ,s.cancle_time
            ,so.pos_store_id
            ,REPLACE(NVL(d.dish_unicode,''),'pg_','') AS dish_unicode
    FROM    sellout_store_dish s
    LEFT JOIN store_org so
    ON      s.store_code = so.store_code
    LEFT JOIN dish_base d
    ON      s.dish_code = d.dish_code
)
,sell_out_dish_material AS 
(
    SELECT  a.data_time
            ,a.pos_store_id
            ,a.dish_code
            ,a.dish_unicode
            ,a.dish_name
            ,b.material_code
            ,a.create_time
            ,a.cancle_time
            ,CAST(HOUR(a.create_time) AS BIGINT) AS sellout_hour
    FROM    sellout_dish_classify a
    LEFT JOIN dish_status b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.dish_unicode = b.dish_unicode
)
,dish_sellout AS 
(
    SELECT  pos_store_id
            ,material_code
            ,CONCAT_WS(',',COLLECT_LIST(dish_unicode)) AS sellout_dish
            ,CONCAT_WS(',',COLLECT_LIST(dish_name)) AS sellout_dish_name
            ,CONCAT_WS(',',COLLECT_LIST(sellout_hour_str)) AS sellout_hours
    FROM    (
                SELECT  DISTINCT pos_store_id
                        ,material_code
                        ,dish_unicode
                        ,dish_name
                        ,CAST(sellout_hour AS STRING) AS sellout_hour_str
                FROM    sell_out_dish_material
                WHERE   material_code IS NOT NULL
                AND     dish_unicode IS NOT NULL
                AND     pos_store_id IS NOT NULL
            ) t
    GROUP BY pos_store_id
             ,material_code
)
,replace_material_sellout_base AS 
(
    SELECT  a.material_code
            ,a.pos_store_id
            ,CASE WHEN NVL(a.begin_available_stock,0) < 0 THEN 0 ELSE NVL(a.begin_available_stock,0) END AS begin_available_stock -- 负库存置0
            -- ,b.dishh_sellout
            ,c.material_group_id
            ,CASE WHEN NVL(rs.sales_amount,0)  < 0 THEN 0 ELSE NVL(rs.sales_amount,0) END AS sales_amount
            ,CASE WHEN NVL(a.begin_available_stock,0) - NVL(rs.sales_amount, 0) < 0 THEN 0 ELSE NVL(a.begin_available_stock,0) - NVL(rs.sales_amount, 0) END AS end_available_stock -- 负库存置0 
            ,CASE WHEN NVL(a.begin_available_stock,0) - NVL(rs.sales_amount, 0) <= 0 THEN 1 ELSE 0 END AS material_sellout  ---开门库存 + 应签未签 - 当日销售 <=0 
    FROM    begin_stock a
    -- LEFT JOIN   (
    --                 SELECT  pos_store_id
    --                         ,material_code
    --                         ,1 AS dishh_sellout
    --                 FROM    dish_sellout
    --             ) b
    -- ON      a.pos_store_id = b.pos_store_id
    -- AND     a.material_code = b.material_code
    INNER JOIN  (
                    SELECT  material_code
                            ,material_group_id
                    FROM    replace_material
                ) c
    ON      a.material_code = c.material_code
    LEFT JOIN reduce_sale rs
    ON      a.pos_store_id = rs.shop_id
    AND     a.material_code = rs.material_code
)
,replace_material_sellout AS 
(
    SELECT  pos_store_id
            ,material_group_id -- min(material_sellout) as material_sellout, 
            ,SUM(begin_available_stock) AS material_group_begin_available_stock
            ,SUM(sales_amount) AS material_group_sales_amount
            ,CASE WHEN SUM(begin_available_stock) - SUM(sales_amount) > 0 THEN 0 ELSE 1 END as material_group_sellout
    FROM    replace_material_sellout_base
    GROUP BY pos_store_id
                ,material_group_id

) 
-- 6. 基础信息（基础信息表分区 = bizdate）
,leadtime AS 
(
    SELECT  store_code
            ,material_code
            ,MAX(leading_time) AS leading_time
    FROM    alg_prd.ads_dish_material_de_time_di
    WHERE   ds = '${bizdate}'
    GROUP BY store_code
             ,material_code
)
,bp AS 
(
    SELECT  pos_store_id
            ,material_code
            ,MAX(CAST(day_diff AS INT)) AS day_diff
    FROM    argo_2.dws_algo_day_diff_df
    WHERE   ds = CONCAT('${bizdate}','11')
    GROUP BY pos_store_id
             ,material_code
)
,recommend_check_latest AS 
(
    SELECT  shop_id
            ,store_code
            ,store_name
            ,material_code
            ,CAST(leading_time AS INT) AS leading_time
            ,recommendunitcode
            ,recommendunit
    FROM    (
                SELECT  shop_id
                        ,store_code
                        ,store_name
                        ,material_code
                        ,leading_time
                        ,recommendunitcode
                        ,recommendunit
                        ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY ds DESC,store_code ) AS rn
                FROM    argo_2.dwd_algo_material_recommend_check_df
                WHERE   SUBSTR(ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')
                AND     SUBSTR(ds,1,8) <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd'),'yyyymmdd')
                AND     SUBSTR(ds,9,2) = 11
            ) t
    WHERE   rn = 1
)
,basics AS 
(
    SELECT  r.shop_id
            ,r.material_code
            ,MAX(r.store_name) AS store_name
            ,NVL(MAX(r.leading_time),NVL(MAX(lt.leading_time),1)) AS leading_time
            ,NVL(MAX(a.day_diff),NVL(MAX(bp.day_diff),1)) AS bp_days
            ,MAX(r.recommendunitcode) AS recommendunitcode
            ,MAX(r.recommendunit) AS recommendunit_name
            ,MAX(b.unit_molecule) AS recommend_unit_molecule
            ,MAX(b.unit_denominator) AS recommend_unit_denominator
    FROM    recommend_check_latest r
    LEFT JOIN   (
                    SELECT  shop_id
                            ,material_code
                            ,day_diff
                    FROM    argo_2.dwd_algo_seal_stock_all_index_df
                    WHERE   ds = '${bizdate}'
                ) a
    ON      r.shop_id = a.shop_id
    AND     a.material_code = r.material_code
    LEFT JOIN leadtime lt
    ON      r.store_code = lt.store_code
    AND     r.material_code = lt.material_code
    LEFT JOIN bp
    ON      r.shop_id = bp.pos_store_id
    AND     r.material_code = bp.material_code
    LEFT JOIN unit_base b
    ON      r.material_code = b.material_code
    AND     r.recommendunitcode = b.material_unit_code
    GROUP BY r.shop_id
             ,r.material_code
)
,sku_base AS 
(
    SELECT  customer_code
            ,sap_code
            ,CONCAT_WS(',',COLLECT_SET(source_code)) AS sku_code
    FROM    argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE   ds = CONCAT('${bizdate}','11')
    AND     (
                (
                            status = 1
                            AND     tag != 2
                )
                OR      (
                            status = 0
                            AND     business_type = 'ZS'
                )
    )
    GROUP BY customer_code
             ,sap_code
)
,material_information AS 
(
    SELECT  a.material_code
            ,a.material_name
            ,a.category_name
            ,a.parent_category_name
            ,a.category_id
            ,a.parent_category_id
            ,a.storage_mode_label
            ,NVL(c.wastage_material_flag,0) AS wastage_material_flag
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,category_name
                        ,parent_category_name
                        ,category_id
                        ,parent_category_id
                        ,storage_mode_label
                        ,ROW_NUMBER() OVER (PARTITION BY material_code ORDER BY material_name ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = '${bizdate}'
            ) a
    LEFT JOIN wastage_materials c
    ON      a.material_code = c.material_code
    WHERE   a.rn = 1
) -- 7. 推荐量（推荐量表分区 = bizdate）
,recommend_order_base AS 
(
    SELECT  customer_code
            ,material_code
            ,order_data AS order_date
            ,order_date_recommend
            ,order_date_real_order
            ,algo_acceptance
    FROM    (
                SELECT  customer_code
                        ,material_code
                        ,order_data
                        ,order_date_recommend
                        ,order_date_real_order
                        ,algo_acceptance
                        ,ROW_NUMBER() OVER (PARTITION BY customer_code,material_code ORDER BY order_data DESC,order_date_recommend DESC,order_date_real_order DESC ) AS rn
                FROM    argo_2.dwd_algo_seal_stock_all_index_df --- 最早数据到2026-01-06
                WHERE   ds = '${bizdate}'
            ) t
    WHERE   rn = 1
) -- 8. 计划到货（开货量表分区 = bizdate，取 23:00 前的订单）
-- , ship_order_raw AS (
--     SELECT  b.store_code
--             ,b.material_code
--             ,MAX(b.material_unit) AS material_unit
--             ,MAX(b.order_date) AS order_date
--             ,MAX(b.receive_time) AS delivery_date
--             ,SUM(NVL(b.real_ship_num_with_spec, 0)) AS real_ship_num_with_spec
--             ,ds
--     FROM alg_prd.ads_algo_material_inventory_turnover_analysis_di b
--     WHERE b.ds <= '${bizdate}'
--     AND b.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'),'yyyymmdd')
--     AND b.receive_time = '${bizdate}'
--     AND b.order_date < b.receive_time
--     GROUP BY b.store_code
--             ,b.material_code
--             ,b.ds
-- )
-- ,ship_order_base AS (
--     SELECT  a.customer_code
--             ,b.material_code
--             ,MAX(b.order_date) AS order_data
--             ,MAX(b.delivery_date) AS delivery_date
--             ,MAX(c.unit_molecule) AS material_unit_molecule
--             ,MAX(c.unit_denominator) AS material_unit_denominator
--             ,CAST(SUM(NVL(b.real_ship_num_with_spec, 0)) AS DOUBLE) AS real_order
--     FROM ship_order_raw b 
--     INNER JOIN (
--         SELECT  material_code
--                 ,material_unit_name
--                 ,unit_molecule
--                 ,unit_denominator
--         FROM argo_2.dwd_jxc_scm_material_unit_base_df
--         WHERE ds = '${bizdate}'
--     ) c
--     ON b.material_code = c.material_code
--     AND b.material_unit = c.material_unit_name
--     INNER JOIN (
--         SELECT DISTINCT customer_code, store_code
--         FROM store_org
--     ) a
--     ON b.store_code = a.store_code
--     GROUP BY a.customer_code
--             ,b.material_code
-- )
-- ;
,earliest_date AS 
(
    --- 订单表只保存最近8天数据，取最早数据日期用于调整历史取数分区
    SELECT  MIN(ds) AS min_ds
    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
)
,ship_order_base AS 
(
    SELECT  a.customer_code
            ,b.sap_product_code AS material_code
            ,MAX(b.unit_no) AS unit_no
            ,MAX(b.unit_name) AS unit_name
            ,MAX(a.order_data) AS order_data -- ,MAX(c.unit_molecule) AS material_unit_molecule
            -- ,MAX(c.unit_denominator) AS material_unit_denominator
            ,CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,TO_CHAR(create_time,'yyyymmdd') AS order_data
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df t --- 订单表只保存最近8天数据
                CROSS JOIN earliest_date e
                WHERE   t.ds = GREATEST('${bizdate}',e.min_ds)
                AND     t.hh = '23'
                AND     t.order_status IN ('finish','process')
                AND     TO_CHAR(t.delivery_date,'yyyymmdd') = '${bizdate}'
                AND     TO_CHAR(create_time,'yyyymmdd') <= '${bizdate}'
            ) a
    INNER JOIN  (
                    SELECT  order_code
                            ,sap_product_code
                            ,NVL(real_ship_num,order_num) AS real_ship_num
                            ,unit_no
                            ,unit_name
                    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df m --- 订单表只保存最近8天数据
                    CROSS JOIN earliest_date e
                    WHERE   m.ds = GREATEST('${bizdate}',e.min_ds)
                    AND     m.hh = '23'
                    AND     m.item_status IN ('ready','delivery','init','receipt')
                ) b
    ON      a.order_code = b.order_code
    INNER JOIN unit_base c
    ON      b.sap_product_code = c.material_code
    AND     b.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,b.sap_product_code
) -- 9. 预测（预测量表分区 = bizdate）
,forecast_t1 AS 
(
    SELECT  shop_id
            ,material_code
            ,forecast_today AS forecast_t1
    FROM    argo_2.dwd_algo_material_recommend_check_df
    WHERE   ds = CONCAT('${bizdate}','11')
)
,forecast_t2 AS 
(
    SELECT  shop_id
            ,material_code
            ,forecast_today AS forecast_t2
    FROM    argo_2.dwd_algo_material_recommend_check_df
    WHERE   ds = CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd'),'11')
)
,forecast_base AS 
(
    SELECT  NVL(a.shop_id,b.shop_id) AS shop_id
            ,NVL(a.material_code,b.material_code) AS material_code
            ,a.forecast_t1
            ,b.forecast_t2
    FROM    forecast_t1 a
    FULL OUTER JOIN forecast_t2 b
    ON      a.shop_id = b.shop_id
    AND     a.material_code = b.material_code
) -- 10.bizdate 过期费用
,overdue_loss AS 
(
    SELECT  sor.pos_store_id
            ,ol.material_code
            ,SUM(ol.material_qty) AS expire_amount
            ,SUM(ol.expire_material_amount) AS expire_money
    FROM    argo_2_dev.src_feishu_store_material_expire_df ol
    INNER JOIN  (
                    SELECT  pos_store_id
                            ,store_name
                    FROM    store_org_raw
                ) sor
    ON      sor.store_name = ol.store_name
    WHERE   SUBSTR(ol.ds,1,8) = GREATEST('${today}',20260603) -- 最早20260603有数
    AND     ol.problem_type = '过期'
    AND     REPLACE(SUBSTR(ol.create_time,1,10),'-','') = '${bizdate}'
    AND     ol.material_code IS NOT NULL
    GROUP BY sor.pos_store_id
             ,ol.material_code
) -- 11.bizdate 借货费用
,borrow_inventory AS 
(
    SELECT  sor.pos_store_id
            ,b.material_code
            ,SUM(b.borrow_amount) AS borrow_amount
            ,SUM(b.borrow_material_amount) AS borrow_money
    FROM    argo_2_dev.src_feishu_store_material_borrow_df b
    INNER JOIN  (
                    SELECT  pos_store_id
                            ,store_name
                    FROM    store_org_raw
                ) sor
    ON      sor.store_name = b.store_name
    WHERE   SUBSTR(b.ds,1,8) = GREATEST('${today}',20260602) -- 最早20260602有数
    AND     b.problem_type = '借货'
    AND     REPLACE(SUBSTR(b.create_time,1,10),'-','') = '${bizdate}'
    AND     b.material_code IS NOT NULL
    GROUP BY sor.pos_store_id
             ,b.material_code
) -- 合并：以 stock_material_base 为驱动粒度（店×料一行）
,combine_result AS 
(
    SELECT  ${bizdate} AS ds
            ,smb.material_code
            ,mi.material_name
            ,sku.sku_code
            ,rm.material_group_id
            ,NVL(rm.replace_material_names,mi.material_name) AS replace_material_names
            ,NVL(rm.replace_materials,smb.material_code) AS replace_materials
            ,mi.parent_category_name
            ,mi.category_name
            ,NVL(mi.wastage_material_flag,0) AS wastage_material_flag
            ,mi.storage_mode_label
            ,smb.material_base_unit_name
            ,bk.material_unit_code
            ,bk.material_unit_name
            ,sa.area
            ,smb.store_code
            ,smb.customer_code
            ,smb.pos_store_id
            ,NVL(bsc.store_name,ob.store_name) AS store_name
            ,CAST(NVL(bsc.bp_days,1) AS BIGINT) AS bp_days
            ,NVL(bsc.leading_time,1) AS leading_time
            ,NVL(rs.sales_amount,0) AS sales_amount
            ,NVL(rs.sales_amount * ob.unit_price,0) AS sales_money
            ,bk.begin_available_stock
            ,NVL(bk.begin_available_stock * ob.unit_price,0) AS begin_available_stock_money
            ,NVL(og.receive_amount,0) AS receive_amount
            ,NVL(og.receive_amount * ob.unit_price,0) AS receive_money
            ,CAST(NVL(smrs.return_num_base_unit,0) AS DOUBLE) AS return_amount
            ,CAST(NVL(smrs.return_money,0) AS DOUBLE) AS return_money
            ,CASE   WHEN bk.begin_available_stock - NVL(rs.sales_amount,0) <= 0 THEN 1
                    ELSE 0
            END AS sellout_numerator ---开门库存 + 应签未签 - 当日销售 <=0 
            ,CASE   WHEN ds.sellout_dish IS NOT NULL THEN ds.sellout_dish_name
                    ELSE 'none'
            END AS sellout_dish
            ,CASE   WHEN ds.sellout_dish IS NOT NULL THEN ds.sellout_hours
                    ELSE 'none'
            END AS sellout_hours
            ,NVL(rms.material_group_sellout,CASE    WHEN bk.begin_available_stock - NVL(rs.sales_amount,0) <= 0 THEN 1 ELSE 0 END --- 没有group_id，填充物料自身的缺货状态
            ) AS replace_sellout_numerator
            ,CASE   WHEN bk.begin_available_stock <= 0 THEN '0'
                    WHEN rs.sales_amount IS NULL THEN 'inf'
                    ELSE CAST(ROUND(bk.begin_available_stock / (rs.sales_amount),4) AS STRING)
            END AS turnover
            ,NVL(og.receive_amount,0) AS actual_delivery_qty
            ,NVL(sob.real_order,0) AS plan_delivery_qty
            ,NVL(smcb.is_cover,0) AS cover_numerator
            ,NVL(smcb.is_cover,0) AS cover_rate
            ,NVL(rob.algo_acceptance,0) AS algo_acceptance_numerator
            ,NVL(rob.algo_acceptance,0) AS algo_acceptance_rate
            ,NVL(rob.algo_acceptance,0) * NVL(smcb.is_cover,0) AS automation_numerator
            ,NVL(rob.algo_acceptance,0) * NVL(smcb.is_cover,0) AS automation_rate
            ,fb.forecast_t1
            ,abs(fb.forecast_t1 - rs.sales_amount) / rs.sales_amount AS t1_forecast_bias
            ,fb.forecast_t2
            ,abs(fb.forecast_t2 - rs.sales_amount) / rs.sales_amount AS t2_forecast_bias
            ,NVL(rob.order_date_recommend,0) AS order_date_recommend_base_unit
            ,NVL(rob.order_date_real_order,0) AS order_date_real_order_base_unit
            ,CASE   WHEN bsc.recommend_unit_denominator IS NOT NULL -- 优先用推荐单位，没有推荐单位时用订单单位
                    THEN NVL(rob.order_date_recommend * bsc.recommend_unit_denominator / bsc.recommend_unit_molecule,0)
                    ELSE NVL(rob.order_date_recommend * smb.unit_denominator / smb.unit_molecule,0)
            END AS order_date_recommend_unit
            ,CASE   WHEN bsc.recommend_unit_denominator IS NOT NULL -- 优先用推荐单位，没有推荐单位时用订单单位
                    THEN NVL(rob.order_date_real_order * bsc.recommend_unit_denominator / bsc.recommend_unit_molecule,0)
                    ELSE NVL(rob.order_date_real_order * smb.unit_denominator / smb.unit_molecule,0)
            END AS order_date_real_order_unit -- ,bk.surplus_available_stock 历史数据缺失
            -- ,concat(${bizdate}, ' 08:00:00') AS last_stock_change_time -- 历史数据缺失
            ,rob.order_date AS last_order_date
            ,ob.store_price
            ,ROUND(ob.material_price,4) AS material_price
            ,ob.adjust_price
            ,ob.unit_price
            ,NVL(bsc.recommend_unit_molecule,smb.unit_molecule) AS material_unit_molecule -- 优先用推荐单位，没有推荐单位时用订单单位
            ,NVL(bsc.recommend_unit_denominator,smb.unit_denominator) AS material_unit_denominator -- 优先用推荐单位，没有推荐单位时用订单单位
            ,sa.prov_name
            ,sa.city_name
            ,NVL(sa.mid_store_flag,0) AS mid_store_flag
            ,NVL(ids.is_sale_dish,0) AS is_sale_dish
            ,NVL(ol.expire_amount,0) AS expire_amount
            ,NVL(ol.expire_money,0) AS expire_money
            ,NVL(bi.borrow_amount,0) AS borrow_amount
            ,NVL(bi.borrow_money,0) AS borrow_money
    FROM    stock_material_base smb
    INNER JOIN order_base ob
    ON      smb.customer_code = ob.customer_code
    AND     smb.material_code = ob.material_code
    LEFT JOIN begin_stock bk
    ON      smb.pos_store_id = bk.pos_store_id
    AND     smb.material_code = bk.material_code
    LEFT JOIN replace_material rm
    ON      smb.material_code = rm.material_code
    LEFT JOIN reduce_sale rs
    ON      smb.pos_store_id = rs.shop_id
    AND     smb.material_code = rs.material_code
    LEFT JOIN add_order_goods og
    ON      smb.pos_store_id = og.shop_id
    AND     smb.material_code = og.material_code
    LEFT JOIN store_material_return_sum smrs
    ON      smb.customer_code = smrs.customer_code
    AND     smb.material_code = smrs.sap_product_code
    LEFT JOIN dish_sellout ds
    ON      smb.pos_store_id = ds.pos_store_id
    AND     smb.material_code = ds.material_code
    LEFT JOIN replace_material_sellout rms
    ON      smb.pos_store_id = rms.pos_store_id
    AND     rm.material_group_id = rms.material_group_id
    LEFT JOIN basics bsc
    ON      smb.pos_store_id = bsc.shop_id
    AND     smb.material_code = bsc.material_code
    LEFT JOIN recommend_order_base rob
    ON      smb.customer_code = rob.customer_code
    AND     smb.material_code = rob.material_code
    LEFT JOIN ship_order_base sob
    ON      smb.customer_code = sob.customer_code
    AND     smb.material_code = sob.material_code
    LEFT JOIN shop_material_cover_base smcb
    ON      smb.customer_code = smcb.customer_code
    AND     smb.material_code = smcb.material_code
    LEFT JOIN store_area sa
    ON      smb.customer_code = sa.customer_code
    AND     smb.pos_store_id = sa.pos_store_id
    LEFT JOIN sku_base sku
    ON      smb.customer_code = sku.customer_code
    AND     smb.material_code = sku.sap_code
    LEFT JOIN forecast_base fb
    ON      smb.pos_store_id = fb.shop_id
    AND     smb.material_code = fb.material_code
    LEFT JOIN material_information mi
    ON      smb.material_code = mi.material_code
    LEFT JOIN dish_sale ids
    ON      smb.pos_store_id = ids.pos_store_id
    AND     smb.material_code = ids.material_code
    LEFT JOIN overdue_loss ol
    ON      smb.pos_store_id = ol.pos_store_id
    AND     smb.material_code = ol.material_code
    LEFT JOIN borrow_inventory bi
    ON      smb.pos_store_id = bi.pos_store_id
    AND     smb.material_code = bi.material_code
) --- 保存之前去重
,combine_result_dedup AS 
(
    SELECT  *
    FROM    (SELECT  a.*
                    ,ROW_NUMBER() OVER (
                        PARTITION BY material_code,pos_store_id 
                        ORDER BY last_order_date DESC,customer_code,store_code ) AS rn -- last_stock_change_time DESC  --- 历史数据缺失
                FROM    combine_result a
            ) t
    WHERE   rn = 1
)
-- INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_material_data_base_df PARTITION (ds = '${bizdate}')
SELECT  material_code
        ,material_name
        ,sku_code
        ,material_group_id
        ,replace_material_names
        ,replace_materials
        ,parent_category_name
        ,category_name
        ,wastage_material_flag
        ,storage_mode_label
        ,material_base_unit_name
        ,material_unit_name
        ,area
        ,customer_code
        ,pos_store_id
        ,store_code
        ,store_name
        ,bp_days
        ,leading_time
        ,sales_amount
        ,sales_money
        ,begin_available_stock
        ,begin_available_stock_money
        ,receive_amount
        ,receive_money
        ,return_amount
        ,return_money
        ,sellout_numerator
        ,1 AS sellout_denominator
        ,sellout_numerator AS sellout_rate
        ,sellout_dish
        ,sellout_hours
        ,replace_sellout_numerator
        ,1 AS replace_sellout_denominator
        ,replace_sellout_numerator AS replace_sellout_rate
        ,turnover
        ,actual_delivery_qty
        ,plan_delivery_qty
        ,cover_numerator
        ,1 AS cover_denominator
        ,cover_rate
        ,algo_acceptance_numerator
        ,1 AS algo_acceptance_denominator
        ,algo_acceptance_rate
        ,automation_numerator
        ,1 AS automation_denominator
        ,automation_rate
        ,forecast_t1
        ,t1_forecast_bias
        ,forecast_t2
        ,t2_forecast_bias
        ,order_date_recommend_base_unit
        ,order_date_recommend_unit
        ,order_date_real_order_base_unit
        ,order_date_real_order_unit
        ,last_order_date
        ,adjust_price
        ,unit_price
        ,material_unit_molecule
        ,material_unit_denominator
        ,prov_name
        ,city_name
        ,mid_store_flag
        ,is_sale_dish
        ,expire_amount
        ,expire_money
        ,borrow_amount
        ,borrow_money
FROM    combine_result_dedup
;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_data_base_df (
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     sku_code STRING COMMENT 'SKU编码',
--     material_group_id STRING COMMENT '替换物料集',
--     replace_material_names STRING COMMENT '替换物料名称集合',
--     replace_materials STRING COMMENT '替换物料编码集合',
--     parent_category_name STRING COMMENT '一级名称',
--     category_name STRING COMMENT '二级名称',
--     wastage_material_flag BIGINT COMMENT '消耗品标识',
--     storage_mode_label STRING COMMENT '温层',
--     material_base_unit_name STRING COMMENT '物料基础单位名称',
--     material_unit_name STRING COMMENT '单位名称',
--     area STRING COMMENT '大仓',
--     customer_code STRING COMMENT '客户编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     bp_days BIGINT COMMENT '订货周期',
--     leading_time BIGINT COMMENT '到货周期',
--     sales_amount DOUBLE COMMENT '销售出库数量',
--     sales_money DOUBLE COMMENT '销售出库金额',
--     begin_available_stock DOUBLE COMMENT '期初可用库存',
-- begin_available_stock_money DOUBLE COMMENT '期初可用库存金额',
-- receive_amount DOUBLE COMMENT '到货数量',
-- receive_money DOUBLE COMMENT '到货金额',
-- return_amount DOUBLE COMMENT '退货数量',
-- return_money DOUBLE COMMENT '退货金额',
-- sellout_numerator BIGINT COMMENT '缺货分子',
-- sellout_denominator BIGINT COMMENT '缺货分母',
-- sellout_rate BIGINT COMMENT '缺货率',
-- sellout_dish STRING COMMENT '缺货菜品',
-- sellout_hours STRING COMMENT '缺货小时',
-- replace_sellout_numerator BIGINT COMMENT '替换物料缺货分子',
-- replace_sellout_denominator BIGINT COMMENT '替换物料缺货分母',
-- replace_sellout_rate BIGINT COMMENT '替换物料缺货率',
-- turnover STRING COMMENT '周转天数',
-- actual_delivery_qty DOUBLE COMMENT '实际到货数量',
-- plan_delivery_qty DOUBLE COMMENT '计划到货数量',
-- cover_numerator BIGINT COMMENT '物料覆盖分子',
-- cover_denominator BIGINT COMMENT '物料覆盖分母',
-- cover_rate BIGINT COMMENT '物料覆盖率',
-- algo_acceptance_numerator BIGINT COMMENT '推荐开货采纳分子',
-- algo_acceptance_denominator BIGINT COMMENT '推荐开货采纳分母',
-- algo_acceptance_rate BIGINT COMMENT '推荐开货采纳率',
-- automation_numerator BIGINT COMMENT '自动化率分子',
-- automation_denominator BIGINT COMMENT '自动化率分母',
-- automation_rate BIGINT COMMENT '自动化率',
--     forecast_t1 DOUBLE COMMENT 'T-1预测量',
--     t1_forecast_bias DOUBLE COMMENT 'T-1预测偏差',
--     forecast_t2 DOUBLE COMMENT 'T-2预测量',
--     t2_forecast_bias DOUBLE COMMENT 'T-2预测偏差',
--     order_date_recommend_base_unit DOUBLE COMMENT 'T-2算法开货量-基础单位',
--     order_date_recommend_unit DOUBLE COMMENT 'T-2算法开货量-订货单位',
--     order_date_real_order_base_unit DOUBLE COMMENT 'T-2实际开货量-基础单位',
--     order_date_real_order_unit DOUBLE COMMENT 'T-2实际开货量-订货单位',
--     last_order_date STRING COMMENT '上次订货日期',
--     adjust_price DOUBLE COMMENT '订货成本价-订货单位',
--     unit_price DOUBLE COMMENT '订货成本价-基础单位',
--     material_unit_molecule DOUBLE COMMENT '单位换算分子',
--     material_unit_denominator DOUBLE COMMENT '单位换算分母'
-- )
-- COMMENT '门店物料基础数据底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );
;
-- SELECT  material_code
--         ,surplus_available_stock
--         ,available_stock
--         ,change_time
--         ,material_unit_code
--         ,material_unit_name
--         ,pos_store_id
--         ,material_name
--         ,ROW_NUMBER() OVER (
--             PARTITION BY pos_store_id, material_code
--             ORDER BY change_time DESC
--         ) AS rn
-- FROM    argo_2.dwd_stock_goods_inventory_snapshot_di
-- WHERE   ds = CONCAT('20260524', '08')
-- and material_code = 1000002
-- SELECT
--     '${bizdate}' AS ds,
--     SUM(sellout_numerator) AS sellout_numerator,
--     SUM(sellout_denominator) AS sellout_denominator,
--     SUM(replace_sellout_numerator) AS replace_sellout_numerator,
--     SUM(replace_sellout_denominator) AS replace_sellout_denominator,
--     SUM(CASE WHEN begin_available_stock > 0 THEN 1 ELSE 0 END) AS begin_available_stock_cnt,
--     SUM(CASE WHEN begin_available_stock is null THEN 1 ELSE 0 END) AS begin_available_stock_null
-- FROM argo_2_dev.dwd_jxc_store_material_data_base_df
-- WHERE ds = '${bizdate}'
-- UNION ALL 
-- SELECT
--     '20260404' AS ds,
--     SUM(sellout_numerator) AS sellout_numerator,
--     SUM(sellout_denominator) AS sellout_denominator,
--     SUM(replace_sellout_numerator) AS replace_sellout_numerator,
--     SUM(replace_sellout_denominator) AS replace_sellout_denominator,
--     SUM(CASE WHEN begin_available_stock > 0 THEN 1 ELSE 0 END) AS begin_available_stock_cnt,
--     SUM(CASE WHEN begin_available_stock is null THEN 1 ELSE 0 END) AS begin_available_stock_null
-- FROM argo_2_dev.dwd_jxc_store_material_data_base_df
-- WHERE ds = '20260404'
-- UNION ALL
-- SELECT
--     '20260531' AS ds,
--     SUM(sellout_numerator) AS sellout_numerator,
--     SUM(sellout_denominator) AS sellout_denominator,
--     SUM(replace_sellout_numerator) AS replace_sellout_numerator,
--     SUM(replace_sellout_denominator) AS replace_sellout_denominator,
--     SUM(CASE WHEN begin_available_stock > 0 THEN 1 ELSE 0 END) AS begin_available_stock_cnt,
--     SUM(CASE WHEN begin_available_stock is null THEN 1 ELSE 0 END) AS begin_available_stock_null
-- FROM argo_2.dwd_jxc_store_material_data_base_df
-- WHERE ds = '20260531';
