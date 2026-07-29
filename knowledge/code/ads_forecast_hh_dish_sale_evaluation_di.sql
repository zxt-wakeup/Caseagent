--odps sql 
--********************************************************************--
--创建时间:2022-11-08 15:44:15
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_forecast_hh_dish_sale_evaluation_di PARTITION (ds,model)
SELECT 
    uuid() as data_id,
    store_code,
    pos_store_id,
    store_name,
    dish_unicode,
    dish_code,
    dish_name,
    standard_code,
    standard_name,
    time_slot,
    CASE WHEN time_slot <8 THEN TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'),1,'dd'),'yyyymmdd') ELSE forecast_date END AS forecast_date,
    real_qty,
    forecast_qty,
    version,
    source,
    model_name,
    getdate() as etl_time,
    CASE WHEN time_slot <8 THEN TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') ELSE ds END AS ds,
    model 
FROM alg_prd.dws_forecast_hh_dish_sale_evaluation_di 
WHERE ds >= '${last_bizdate}' 
AND model = 'final'
AND CASE WHEN time_slot <8 THEN TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') ELSE ds END >= '${bizdate}' 