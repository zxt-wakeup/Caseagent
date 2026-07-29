--odps sql 
--********************************************************************--
--创建时间:2026-01-29 17:45:01
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT pos_store_id,dish_code,count(1) cnt 
FROM 
argo_2.dwd_jxc_dish_sales_deviation_analysis_df
WHERE ds=2026012918
GROUP BY pos_store_id,dish_code
HAVING cnt>1


SELECT pos_store_id,dish_code,material_code,count(1) cnt 
FROM 
argo_2.ads_jxc_dish_sales_analysis_df
WHERE ds=2026012918
GROUP BY pos_store_id,dish_code,material_code
HAVING cnt>1



SELECT shop_id,material_code,count(1) cnt 
FROM 
argo_2.dws_jxc_secondary_replenishment_df 
WHERE ds=2026012918
GROUP BY shop_id,material_code
HAVING cnt>1

SELECT pos_store_id,material_code,count(1) cnt 
FROM argo_2.dwd_jxc_material_sales_deviation_analysis_df
WHERE ds = 2026012918
GROUP BY pos_store_id,material_code
HAVING cnt>1


SELECT pos_store_id,material_code,count(1) cnt 
    FROM argo_2.dwd_jxc_material_sales_abnormal_deviation_analysis_df
    WHERE ds=2026012918
    GROUP BY pos_store_id,material_code
HAVING cnt>1


SELECT *
FROM argo_2.dws_jxc_secondary_replenishment_df
WHERE ds=2026012918 AND shop_id='4010F6F09A77ACE2000163E06628F014' and material_code='3002482'

select pos_store_id,material_code,get_json_object(unit_no,'$.1') as open_unit_code,
            get_json_object(unit_name,'$.1') as open_unit_name
        from argo_2.dwd_algo_material_strategy_optimize_df
        where ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df') AND get_json_object(unit_no,'$.1') IS NOT NULL 
        and pos_store_id='4010F6F09A77ACE2000163E06628F014' and material_code='3002482'
    

SELECT *
FROM (
    SELECT a.data_id,b.shop_id,b.store_name,b.material_code,b.material_name,
        recommend,c.final_date,d.forecast_qty AS sellday_forecast_qty,recommend_unit
            FROM (
        select a.data_id,recommend,recommend_unit
        from argo_2.dwd_seal_stock_extract_check_df_transfer a 
        
        WHERE ds=MAX_PT('argo_2.dwd_seal_stock_extract_check_df_transfer')
    ) a 
    INNER JOIN (
        select *
        from argo_2.ads_algo_material_recommend_check_df
        WHERE ds=concat('${today}','11') and shop_id='4010F6F09A77ACE2000163E06628F014' and material_code='3002482'
    ) b ON a.data_id = b.data_id
    INNER JOIN (
        select *
        from argo_2.dwd_algo_theory_stock_df
        WHERE ds=concat('${today}','11')
    ) c ON b.shop_id=c.pos_store_id and b.material_code=c.material_code
    INNER JOIN (
        select b.pos_store_id,a.material_code,a.biz_date,a.forecast_qty
        from alg_prd.ads_forecast_dish_sale_data_di a 
        LEFT JOIN (
            SELECT  store_code,pos_store_id
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        )b ON a.store_code=b.store_code
        where ds=MAX_PT('alg_prd.ads_forecast_dish_sale_data_di')
    )d ON d.pos_store_id=b.shop_id and b.material_code=d.material_code and c.final_date=d.biz_date
)t 

SELECT 
        material_unit_code,material_unit_name,material_code,unit_denominator ,
        unit_molecule,material_base_unit_code,material_base_unit_name as unit_name 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}' and material_code='3002482' and material_unit_name='件'






select pos_store_id,dish_code,material_code,main_dish_flag,material_name
from argo_2.dim_jxc_bom_base_df
where ds=MAX_PT('argo_2.dim_jxc_bom_base_df') and pos_store_id='4010F6F09A77ACE2000163E06628F014' 
    and dish_code='01060061' and material_code='1012639'

SELECT *
FROM 
alg_prd.src_aidish_pro_dish_bom_df
WHERE ds=MAX_PT('alg_prd.src_aidish_pro_dish_bom_df') and dish_code='01060061'

WITH 
dish_list_detail_hi as (
    SELECT a.id,a.shop_id,a.dish_name,a.unit,a.dish_standard_id,a.quantity
        ,from_unixtime(CAST(a.order_time / 1000 AS BIGINT))	AS order_time_ex
        ,HOUR(from_unixtime(CAST(a.order_time / 1000 AS BIGINT))) AS order_hour
        ,TO_CHAR(from_unixtime(CAST(a.order_time / 1000 AS BIGINT)),'yyyymmdd') AS order_ds
        ,CASE 
            WHEN dish_type IN (1, 3) THEN concat(trim(dish_standard_id), '-', trim(dish_id), '-', trim(shop_id))
            WHEN dish_type = 4 THEN concat(trim(dish_id), '-', trim(shop_id))
            ELSE ''
        END AS stand_id,table_bill_id,min(hs) AS hs
    FROM 
        udi.src_jxc_pos_pro_dish_list_detail_hi  a 
    WHERE a.hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd'),'08')
    GROUP BY a.id,a.shop_id,a.dish_name,a.unit,a.dish_standard_id,a.quantity,a.order_time,a.dish_type,a.table_bill_id,a.dish_id
)
SELECT 
        *
    FROM 
    (
        SELECT a.id,a.shop_id,a.dish_name,a.unit,a.dish_standard_id,a.quantity,order_hour,order_ds,stand_id,table_bill_id
        FROM 
            dish_list_detail_hi  a 
        WHERE  a.hs>=concat('${today}','08')
            AND order_ds = '${today}'
            AND order_hour >= 8
            AND order_hour < '${hour}' and  a.shop_id='40CF823CA360DE50000163E06628F003'  
    )a 
    INNER JOIN(
        SELECT mdm_dish_id 
                ,store_name
                ,dish_name 
                ,dish_code
                ,standard_name
                ,standard_id
        FROM cmdm.dim_itm_dish
        WHERE ds=MAX_PT('cmdm.dim_itm_dish')
    )b ON a.stand_id = b.mdm_dish_id 
    where dish_code='09020448'
  

-- -- 创建销量偏差率表
DROP TABLE argo_2_dev.dwd_jxc_dish_sales_deviation_analysis_df;
-- 创建菜品销量偏差分析表
CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_dish_sales_deviation_analysis_df (
    pos_store_id               STRING COMMENT '门店ID',
    store_name                 STRING COMMENT '门店名称',
    dish_code                  STRING COMMENT '菜品编码',
    dish_name                  STRING COMMENT '菜品名称',
    adb_date                   STRING COMMENT '业务日期',
    date_attribute             STRING COMMENT '日期属性（高峰/低峰）',
    today_sales_quantity       STRING COMMENT '今日销售数量',
    history_avg_sales_quantity STRING COMMENT '历史同期平均销售数量',
    today_sales_deviation_rate       STRING COMMENT '销售偏差率（今日/历史平均）',
    today_sales_growth_rate          STRING COMMENT '销售增长率（(今日-历史)/历史）',
    history_avg_sales_quantity_after STRING COMMENT '本时段后历史同期平均销售数量',
    forecast_sales_after_hour_quantity STRING COMMENT '本时段后预测销售数量',
    forecast_today_sales_quantity    STRING COMMENT '预测销售数量',
    today_avg_table_sales      STRING COMMENT '今日桌均销量',
    history_avg_table_sales    STRING COMMENT '历史桌均销量'
)
COMMENT '进销存-菜品销量偏差分析表（对比今日销售与历史同期水平，识别异常波动）'
PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')
