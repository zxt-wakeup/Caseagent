--@exclude_input=alg_prd.ods_forecast_model_priority
--odps sql 
--********************************************************************--
--创建时间:2022-09-06 18:08:52
--创建者:孙文润 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE  alg_prd.dws_forecast_dish_calssify_result_di
PARTITION (ds='${bizdate}')
SELECT 
   store_code
   ,dish_type_children_code
   ,forecast_date
   ,forecast_qty
   ,calc_log
   ,version
   ,source
FROM 
   (SELECT 
       b1.store_code,b1.dish_type_children_code,b1.forecast_date,b1.forecast_qty,b1.source,b1.version,b1.calc_log
       ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.dish_type_children_code,b1.forecast_date ORDER BY b2.priority) AS rn  
   FROM 
       (SELECT 
           store_code,dish_type_children_code,forecast_date,forecast_qty,source,version,calc_log
       FROM 
           alg_prd.dwd_forecast_dish_calssify_model_di
       WHERE 
           ds = '${bizdate}'
       ) b1
   LEFT JOIN 
       (SELECT priority,source FROM alg_prd.ods_forecast_model_priority WHERE type = 'forecast_dish_calss'
       ) b2
   ON  b1.source = b2.source
   ) a
WHERE 
   a.rn = 1
;

