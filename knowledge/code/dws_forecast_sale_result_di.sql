--@exclude_input=alg_prd.dwd_forecast_sale_model_di
--@exclude_input=alg_prd.dwd_forecast_sale_model_di
--@exclude_input=alg_prd.ods_forecast_model_priority
--odps sql 
--********************************************************************--
--创建时间:2022-08-15 14:52:53
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- INSERT OVERWRITE TABLE alg_prd.dws_forecast_sale_result_di PARTITION (ds='${bizdate}')
-- SELECT
--   store_code,
--   forecast_date,
--   time_region,
--   forecast_buss_income,
--   '' AS calc_log,
--   '' AS version,
--   source,
--   GETDATE()
--  FROM alg_prd.dwd_forecast_sale_model_di
--  WHERE ds = '${bizdate}'
--  AND source='hw'
-- ;

INSERT OVERWRITE TABLE  alg_prd.dws_forecast_sale_result_di
PARTITION (ds='${bizdate}')
SELECT 
   store_code
   ,forecast_date
   ,time_region
   ,forecast_buss_income
   ,calc_log
   ,version
   ,source
   ,GETDATE()
FROM 
   (SELECT 
       b1.store_code,b1.time_region,b1.forecast_date,b1.forecast_buss_income,b1.source,b1.version,b1.calc_log
       ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.time_region,b1.forecast_date ORDER BY b2.priority) AS rn  
   FROM 
       (SELECT 
           store_code,time_region,forecast_date,forecast_buss_income,source,version,calc_log
       FROM 
           alg_prd.dwd_forecast_sale_model_di
       WHERE 
           ds = '${bizdate}'
       ) b1
   LEFT JOIN 
       (SELECT priority,source FROM alg_prd.ods_forecast_model_priority WHERE type = 'forecast_income'
       ) b2
   ON  b1.source = b2.source
   ) a
WHERE 
   a.rn = 1
;