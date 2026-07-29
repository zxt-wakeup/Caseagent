--@exclude_input=alg_prd.ads_forecast_material_sale_data_di_v1
--@exclude_input=alg_prd.ads_forecast_dish_sale_data_di
--@exclude_input=alg_prd.ods_forecast_model_priority
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-07-14 14:27:14
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with date_type as (
    SELECT  
    TO_CHAR(date_time,'yyyymmdd') as ds, is_holiday
    FROM 
    cmdm.dim_date_ya 
),
material_data as (
    SELECT *
    FROM 
    alg_prd.ads_forecast_final_sale_data_hi
    WHERE 
    ds='${bizdate}'
),
dish_data as (
    SELECT *
    FROM 
    alg_prd.ads_forecast_dish_sale_data_di
    WHERE 
    ds='${bizdate}'
),
model_priority as (
    SELECT * 
    FROM 
    alg_prd.ods_forecast_model_priority
    WHERE 
    type='forecast_fusion'
)
INSERT OVERWRITE TABLE  alg_prd.ads_forecast_final_sale_data_di PARTITION (ds='${bizdate}')
SELECT 
    a.store_code
    ,a.material_code
    ,a.material_name
    ,a.stock_unit
    ,a.biz_date
    ,a.forecast_qty
    ,a.forecast_version
    ,a.source2
    ,a.calc_date
    ,a.etl_time
    ,a.flag
FROM (
    SELECT 
    b1.store_code,b1.material_code,b1.material_name,b1.stock_unit,b1.biz_date,b1.forecast_qty,
    b2.source as source2,b1.forecast_version,b1.calc_date,b1.etl_time,b1.flag,b2.priority,b1.is_holiday
    ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.material_code,b1.biz_date ORDER BY b2.priority) AS rn
    FROM (
        SELECT store_code,material_code,material_name,stock_unit,biz_date,forecast_qty,forecast_version,source,calc_date,etl_time,flag,k2.is_holiday
        FROM dish_data k1
        JOIN date_type k2
        ON k1.biz_date=k2.ds

        UNION ALL

        SELECT store_code,material_code,material_name,stock_unit,biz_date,forecast_qty,forecast_version,source,calc_date,etl_time,flag,k2.is_holiday
        FROM material_data k3
        JOIN date_type k2
        ON k3.biz_date=k2.ds
        WHERE k2.is_holiday=0

    ) b1
    LEFT JOIN (
        SELECT priority,source FROM model_priority
    ) b2
    ON  b1.source = b2.source
) a
WHERE a.rn = 1

