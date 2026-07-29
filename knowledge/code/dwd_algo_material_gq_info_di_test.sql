--odps sql 
--********************************************************************--
--创建时间:2026-06-30 11:06:51
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--历史销量cv 物料集+门店维度
WITH dish_status AS 
(
    SELECT  DISTINCT material_code
            ,pos_store_id
    FROM    argo_2.dwd_dish_status_df
    WHERE   ds = '${bizdate}'
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
)

--- 过滤条件2:门店bizdate最近30日有订货
-- ,shop_order_base AS (
-- SELECT
--     pos_store_id,
--     material_code, 
--     min(REPLACE(SUBSTR(create_time, 1, 10), '-', '')) AS create_date,
--     COUNT(*) AS cnt
-- FROM argo_2_dev.dwd_jxc_order_store_material_price_df
-- WHERE ds = GREATEST('20260502', '${bizdate}')
--   AND store_code IS NOT NULL
--   AND material_code IS NOT NULL
--   AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') >=
--       TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'),-30,'dd'),'yyyymmdd')
--   AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') < TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'),-1,'dd'),'yyyymmdd')
-- GROUP BY
--     pos_store_id, material_code
-- ORDER BY
--     pos_store_id, material_code
-- )
-- 在聚合前，基于门店可售卖商品、近30天有订货条件，再次过滤条目（兜底）
,focus_result AS (
    SELECT  db.*
    -- from argo_2_dev.dwd_jxc_store_material_data_base_df db  --- 历史回刷数据用测试表
    from argo_2.dwd_jxc_store_material_data_base_df db  --- 实时计算用生产表
    inner join dish_status ds 
    on db.pos_store_id = ds.pos_store_id 
    and db.material_code = ds.material_code 
    -- inner join shop_order_base sob
    -- on      sob.pos_store_id = db.pos_store_id
    -- and     sob.material_code = db.material_code
    where   db.ds = ${bizdate}   
    -- and     ((forecast_t1 IS NOT NULL AND wastage_material_flag = 0) OR wastage_material_flag = 1)    ---- 过滤没有预测的非消耗品
)
,focus_result_adj AS 
(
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
            ,sellout_denominator
            ,sellout_rate
            ,sellout_dish
            ,sellout_hours
            ,CASE   WHEN material_group_id IS NULL THEN sellout_numerator
                    ELSE replace_sellout_numerator
            END AS replace_sellout_numerator
            ,replace_sellout_denominator
            ,replace_sellout_rate
            ,turnover
            ,actual_delivery_qty
            ,plan_delivery_qty
            ,cover_numerator
            ,cover_denominator
            ,cover_rate
            ,algo_acceptance_numerator
            ,algo_acceptance_denominator
            ,algo_acceptance_rate
            ,automation_numerator
            ,automation_denominator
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
            ,ds
            ,NVL(material_group_id,material_code) AS material_group_id_adj
    FROM    focus_result fr
) --- 2.维度聚合(门店-一级分类-温层-是否消耗品-物料组)
INSERT OVERWRITE TABLE argo_2_dev.dwd_algo_material_gq_info_di_test PARTITION (ds = '${bizdate}')
SELECT  customer_code
        ,pos_store_id
        ,store_code
        ,MAX(store_name) AS store_name
        ,MAX(prov_name) AS prov_name
        ,MAX(city_name) AS city_name
        ,MAX(mid_store_flag) AS mid_store_flag
        ,material_group_id_adj
        ,MAX(parent_category_name) AS parent_category_name
        ,MAX(category_name) AS category_name
        ,MAX(is_sale_dish) AS is_sale_dish
        ,COUNT(DISTINCT material_code) AS material_cnt
        ,MAX(CAST(wastage_material_flag AS INT)) AS wastage_material_flag
        ,MAX(
            CASE    WHEN storage_mode_label = 'FROZEN' THEN '冷冻'
                    WHEN storage_mode_label = 'NORMAL' THEN '常温'
                    WHEN storage_mode_label = 'REFRIGERATE' THEN '冷藏'
                    ELSE storage_mode_label
            END
        ) AS storage_mode_label
        ,MAX(material_base_unit_name) AS material_base_unit_name
        ,MAX(material_unit_name) AS material_unit_name
        ,MAX(area) AS area
        ,MAX(bp_days) AS bp_days
        ,MAX(leading_time) AS leading_time
        ,SUM(NVL(sales_amount,0)) AS sales_amount
        ,SUM(NVL(sales_money,0)) AS sales_money
        ,SUM(NVL(begin_available_stock,0)) AS begin_available_stock
        ,SUM(NVL(begin_available_stock_money,0)) AS begin_available_stock_money
        ,SUM(NVL(receive_amount,0)) AS receive_amount
        ,SUM(NVL(receive_money,0)) AS receive_money
        ,SUM(NVL(return_amount,0)) AS return_amount
        ,SUM(NVL(return_money,0)) AS return_money
        ,MIN(NVL(sellout_numerator,0)) AS sellout_numerator
        ,1 AS sellout_denominator
        ,MIN(NVL(sellout_denominator,0)) AS sellout_rate
        ,MIN(NVL(replace_sellout_numerator,0)) AS replace_sellout_numerator
        ,1 AS replace_sellout_denominator
        ,MIN(NVL(replace_sellout_numerator,0)) AS replace_sellout_rate
        ,SUM(NVL(begin_available_stock,0)) / SUM(NVL(sales_amount,0)) AS turnover
        ,SUM(NVL(actual_delivery_qty,0)) AS actual_delivery_qty
        ,SUM(NVL(plan_delivery_qty,0)) AS plan_delivery_qty
        ,MAX(cover_numerator) AS cover_numerator
        ,1 AS cover_denominator
        ,MAX(cover_numerator) AS cover_rate
        ,MAX(algo_acceptance_numerator) AS algo_acceptance_numerator
        ,1 AS algo_acceptance_denominator
        ,MAX(algo_acceptance_numerator) AS algo_acceptance_rate
        ,MAX(automation_numerator) AS automation_numerator
        ,1 AS automation_denominator
        ,MAX(automation_numerator) AS automation_rate
        ,SUM(NVL(forecast_t1,0)) AS forecast_t1
        ,AVG(t1_forecast_bias) AS t1_forecast_bias
        ,SUM(NVL(forecast_t2,0)) AS forecast_t2
        ,AVG(t2_forecast_bias) AS t2_forecast_bias
        ,SUM(NVL(order_date_recommend_base_unit,0)) AS order_date_recommend_base_unit
        ,SUM(NVL(order_date_recommend_unit,0)) AS order_date_recommend_unit
        ,SUM(NVL(order_date_real_order_base_unit,0)) AS order_date_real_order_base_unit
        ,SUM(NVL(order_date_real_order_unit,0)) AS order_date_real_order_unit
        ,MAX(last_order_date) AS last_order_date
        ,SUM(NVL(expire_amount,0)) AS expire_amount
        ,SUM(NVL(expire_money,0)) AS expire_money
        ,SUM(NVL(borrow_amount,0)) AS borrow_amount
        ,SUM(NVL(borrow_money,0)) AS borrow_money
FROM    focus_result_adj
GROUP BY customer_code
         ,pos_store_id
         ,store_code
         ,material_group_id_adj

