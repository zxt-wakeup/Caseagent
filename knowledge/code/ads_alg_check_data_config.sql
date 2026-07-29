--odps sql 
--********************************************************************--
--创建时间:2025-04-22 10:52:56
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT * FROM alg_prd.ads_alg_check_data_config;

DROP TABLE if EXISTS  alg_prd.ads_alg_check_data_config;
CREATE table if not EXISTS alg_prd.ads_alg_check_data_config(
    table_name STRING,
	check_rule STRING,
	check_task_hour STRING ,
	check_task_realtime int,
    group_by_cols STRING,
    task_type STRING,
    sql_where STRING 
) 
TBLPROPERTIES("transactional"="true", 'comment'='数据质量监控');


UPDATE alg_prd.ads_alg_check_data_config SET check_task_realtime = 0
WHERE table_name = 'alg_prd.dwd_strategy_inputdata_merge_di'; 

UPDATE alg_prd.ads_alg_check_data_config SET check_task_realtime = 0
WHERE table_name = 'alg_prd.dws_forecast_dish_sale_result_di'; 


UPDATE alg_prd.ads_alg_check_data_config SET check_task_hour = '11,12,13,14,15,18,19,20,21'
WHERE table_name = 'alg_prd.ads_algo_material_recommend_check_df'; 


UPDATE alg_prd.ads_alg_check_data_config SET table_name = 'alg_prd_dev.dwd_forecast_dish_sale_data_di'
WHERE table_name = 'alg_prd.dwd_forecast_dish_sale_data_di'; 

DELETE from alg_prd.ads_alg_check_data_config  WHERE table_name = 'alg_prd.dwd_forecast_dish_sale_data_di';



INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd.dwd_strategy_inputdata_merge_di' AS table_name
    ,'check_data_cnt,check_data_duplicate' AS check_sql
    ,'10,11,12,13,14,15,16,17,18,19,20' AS check_task_hour
    ,0 AS check_task_realtime
    ,'pos_store_id,material_code'
    ,'hour' AS task_type
    ,'1=1' AS sql_where;




INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd.src_algo_material_inspec_hood_df' AS table_name
    ,'check_data_cnt,check_data_duplicate' AS check_sql
    ,'11,13' AS check_task_hour
    ,1 AS check_task_realtime
    ,'pos_store_id,material_code'
    ,'day' AS task_type
    ,'1=1' AS sql_where;


INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd.ads_algo_material_recommend_check_df' AS table_name
    ,'check_data_cnt,check_data_duplicate' AS check_sql
    ,'11,12,13,14,15,18,19,20' AS check_task_hour
    ,0 AS check_task_realtime
    ,'shop_id,material_code'
    ,'hour' AS task_type
    ,'1=1' AS sql_where;;


INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd.dws_forecast_dish_sale_result_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'12' AS check_task_hour
    ,0 AS check_task_realtime
    ,''
    ,'day' AS task_type
    ,'1=1' AS sql_where;


INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd.dws_forecast_table_result_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'11' AS check_task_hour
    ,0 AS check_task_realtime
    ,''
    ,'day' AS task_type
    ,'1=1' AS sql_where;



INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd_dev.dwd_forecast_dish_sale_data_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'10,11,12,13,14,15,18,19,20' AS check_task_hour
    ,1 AS check_task_realtime
    ,'' AS group_by_cols
    ,'bizdate_hour' AS task_type
    ,'type="tak"' AS sql_where;


INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd_dev.dwd_forecast_dish_sale_data_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'10,11,12,13,14,15,18,19,20' AS check_task_hour
    ,1 AS check_task_realtime
    ,'' AS group_by_cols
    ,'bizdate_hour' AS task_type
    ,'type="pot_taste"' AS sql_where;

INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd_dev.dwd_forecast_dish_sale_data_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'10,11,12,13,14,15,18,19,20' AS check_task_hour
    ,1 AS check_task_realtime
    ,'' AS group_by_cols
    ,'bizdate_hour' AS task_type
    ,'type="pot"' AS sql_where;

INSERT INTO alg_prd.ads_alg_check_data_config
SELECT 
    'alg_prd_dev.dwd_forecast_dish_sale_data_di' AS table_name
    ,'check_data_cnt' AS check_sql
    ,'10,11,12,13,14,15,18,19,20' AS check_task_hour
    ,1 AS check_task_realtime
    ,'' AS group_by_cols
    ,'bizdate_hour' AS task_type
    ,'type="dish"' AS sql_where;