--@exclude_output=alg_prd.dwd_forecast_dish_sale_ratio_model_di
--@exclude_input=alg_prd.dwd_forecast_dish_sale_ratio_model_di
--@exclude_input=alg_prd.ods_forecast_model_priority
--odps sql 
--********************************************************************--
--创建时间:2023-04-03 15:02:43
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--合并兜底分支，关联优先级表，然后取final的数
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_ratio_model_di PARTITION (ds='${bizdate}',source='final' )
SELECT 
store_code
,dish_unicode
,dish_type_children_code
,forecast_date
,forecast_ratio
,calc_log
,version
FROM 
(
SELECT 
t0.store_code
,t0.dish_unicode
,t0.dish_type_children_code
,t0.forecast_date
,t0.forecast_ratio
,t0.calc_log
,t0.version
,t0.source AS source1
,t1.priority
,t1.source AS source2
,ROW_NUMBER() OVER(PARTITION BY t0.store_code,t0.dish_unicode,t0.forecast_date ORDER BY t1.priority) AS rn  
FROM 
(
SELECT  
store_code
,dish_unicode
,dish_type_children_code
,forecast_date
,forecast_ratio
,calc_log
,version
,source
FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE   ds = '${bizdate}'
AND     source IN ('lgbm_new_dish' , 'lgbm')
--AND     source = 'lgbm' 
) t0
LEFT JOIN (
              SELECT  priority
                      ,source
              FROM    alg_prd.ods_forecast_model_priority --算法优先级表
              WHERE   TYPE = 'forecast_dish_ratio'
          ) t1
ON 
t1.source = t0.source
) t2
WHERE rn = 1 ;
