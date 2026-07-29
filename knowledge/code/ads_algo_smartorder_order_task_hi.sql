--@exclude_input=alg_prd.algo_smartorder_order_task_hi
--odps sql 
--********************************************************************--
--创建时间:2023-01-16 18:48:19
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT INTO TABLE alg_prd.ads_algo_smartorder_order_task_hi
PARTITION (ds='${calc_date}')
SELECT 
    uuid() AS data_id
    ,version
    ,calc_date
    ,calc_hour
    ,create_time
    ,finish_time
    ,status_code
    ,status_msg
    ,run_log
    ,order_cnt
    ,success_order_cnt
    ,error_order_cnt
    ,warning_order_cnt
    ,conf
    ,order_conf
    ,source
    ,'${calc_date}'   AS  adb_time
    ,calc_hour AS adb_hour
    ,TO_DATE('${calc_date}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
    FROM 
    alg_prd.algo_smartorder_order_task_hi 
    WHERE ds = '${calc_date}' AND hh = 'result'