

-- with task_base as (
--         SELECT 'self_prepare' AS is_self_prepare -- 是否自备菜门店
--         ,adb_time
--                 ,store_code
--                 ,store_name
--                 ,SUM(final_task_num_sys+final_task_num_zj) AS actual_quantity -- 确认促销数量
--                 ,SUM(pay_quantity_zj+pay_quantity_sys) AS pay_quantity -- 实际促销数量
--                 ,SUM(pay_money_sys+pay_money_zj) AS pay_money -- 实际促销金额
--         FROM uds.ads_itm_self_prepare_dish_task_detail_mi
--         WHERE adb_time between replace('${start_time}','-','') and replace('${end_time}','-','')
--         and ms = MAX_PT('uds.ads_itm_self_prepare_dish_task_detail_mi')
--         GROUP BY store_code,adb_time, store_name
--         UNION 
--         SELECT 'no_self_prepare' AS is_self_prepare -- 是否自备菜门店
--         ,adb_time
--                 ,store_code, store_name
--                 ,SUM(final_task_num_sys+final_task_num_zj) AS actual_quantity -- 确认促销数量
--                 ,SUM(pay_quantity_zj+pay_quantity_sys) AS pay_quantity  -- 实际促销数量
--                 ,SUM(pay_money_sys+pay_money_zj) AS pay_money-- 实际促销金额
--         FROM uds.ads_itm_finishdish_out_task_shop_mi
--         WHERE adb_time between replace('${start_time}','-','') and replace('${end_time}','-','')
--         and ms = MAX_PT('uds.ads_itm_finishdish_out_task_shop_mi')
--         GROUP BY store_code,adb_time, store_name
-- )

-- ,mid_store AS (
--     SELECT
--         distinct store_name,
--         REPLACE(take_date, '-', '') AS take_date,
--         1 as mid_store_flag
--     FROM argo_2.src_feishu_argo_mid_store_df
--     WHERE 
--         ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
--       AND flag = '是'
--       AND REPLACE(take_date, '-', '') <= '${bizdate}'
-- )

-- , store_database as (
--     select store_name, pos_store_id,  task_sale_money
--     from argo_2.dwd_jxc_store_data_base_df 
--     where ds = '20260701'
-- )

-- , res as (
--     select adb_time, is_self_prepare, store_code, c.pos_store_id, a.store_name, nvl(mid_store_flag,0) as mid_store_flag, pay_quantity, pay_money, task_sale_money
--     from task_base a 
--     left join mid_store b 
--     on a.store_name = b.store_name
--     left join store_database c 
--     on a.store_name = c.store_name
-- )



-- -- select sum(task_sale_money) from store_database


-- -- select * from uds.ads_itm_finishdish_out_task_shop_mi
-- -- where ms = 202607



-- -- SELECT  * 
-- -- FROM    udi.src_supply_td_shop_hf a
-- -- where pt = MAX_PT('udi.src_supply_td_shop_hf')
-- -- -- and store_name like '%北京一百三十四%'
-- -- and standard_store_code = 130334



-- -- SELECT  *
-- -- FROM    argo_2.dwd_algo_material_recommend_check_df 
-- -- where ds >= 2026060111
-- -- -- and store_name like '%北京一百三十四%'
-- -- and store_name like '%一百三十四%'

--- 订货日
with 
real_order_head AS (
    SELECT  a.order_code
            ,a.customer_code
            ,TO_CHAR(a.create_time,'yyyymmdd') AS order_date
            ,a.ds
            ,a.delivery_date
            ,a.order_status 
            ,case when a.order_status = 'cancel' then 1 else 0 end as order_cancel
    FROM    udi.ods_supc_gyl_t_hi_order_hh_df a
    WHERE   a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd')
            AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     a.hh = '23'
    AND     a.order_status IN ('finish','process','cancel')
    AND     TO_CHAR(a.create_time, 'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') 
    AND     REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') = '${bizdate}' 
)


,real_order_item AS (
    SELECT  b.order_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,b.order_num AS org_order_num
            ,NVL(b.real_ship_num,b.order_num) AS real_ship_num
            ,b.unit_no
            ,b.ds
            ,b.item_status
            ,case when b.item_status = 'cancel' then 1 else 0 end as item_cancel
    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df b
    WHERE   b.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd')
            AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     b.hh = '23'
    AND     b.item_status IN ('ready','delivery','init','receipt')
    AND     b.sap_product_code = 1000538
)

,real_order_raw AS (
    SELECT  a.customer_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,a.order_date
            ,a.ds
            ,b.org_order_num
            ,case when a.order_cancel + b.item_cancel >0 then 0 else b.real_ship_num end as real_ship_num
            ,b.unit_no
            ,a.order_code
            ,a.delivery_date
            ,case when a.order_cancel + b.item_cancel >0 then 1 else 0 end as is_order_cancel    
    FROM    real_order_head a
    INNER JOIN real_order_item b
    ON      a.order_code = b.order_code
    AND     a.ds = b.ds
)

select * from real_order_raw 
