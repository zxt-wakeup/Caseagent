--odps sql 
--********************************************************************--
--创建时间:2026-03-09 14:19:41
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_model_priority PARTITION(type = 'forecast_table')
SELECT if(source='holiday_cat_v1_clip',0,1) source
FROM alg_prd.ods_forecast_model_priority
WHERE type = 'forecast_table'
UNION 
select '20','holiday_cat_v1_clip'


SELECT *
FROM alg_prd.ods_forecast_model_priority
WHERE type = 'forecast_table'



INSERT OVERWRITE TABLE alg_prd.ods_forecast_model_priority PARTITION(type = 'forecast_table')
SELECT if(source='holiday_cat_v1_clip',20,priority) as priority, source
FROM alg_prd.ods_forecast_model_priority
WHERE type = 'forecast_table'