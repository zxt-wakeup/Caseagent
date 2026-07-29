--@exclude_input=alg_prd.ads_forecast_table_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2022-09-15 10:13:38
--创建者:孙文润 
--所属主题：算法域
--功能说明：t+1桌数推送智能人事数据库
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 

INSERT OVERWRITE TABLE alg_prd.ads_znrs_forecast_table_evaluation_di PARTITION (ds='${tomdate}')
SELECT UUID()               AS id
      ,store_code           AS out_code
      ,data_time            AS daytime
      ,SUM(NVL(forecast_qty,0))    AS table_bum
      ,'N'                   AS dr
      ,GETDATE()            AS ts
FROM alg_prd.ads_forecast_table_evaluation_di
where ds='${tomdate}'
AND model='final'
GROUP BY store_code,data_time
;
