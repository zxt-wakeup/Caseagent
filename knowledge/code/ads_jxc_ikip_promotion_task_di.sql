--odps sql 
--********************************************************************--
--创建时间:2023-09-15 14:08:30
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_jxc_ikip_promotion_task_di PARTITION (ds = '${bizdate}')
SELECT  UUID() AS data_id
        ,day
        ,store_code
        ,store_name
        ,store_type
        ,create_cnt
        ,execute_cnt
        ,order_time
        ,order
        ,'${bizdate}' AS adb_time
        ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
        ,GETDATE() AS etl_time
FROM    alg_prd.dws_jxc_ikip_promotion_task_di
WHERE   ds = ${bizdate}







-- DROP TABLE IF EXISTS alg_prd.ads_jxc_ikip_promotion_task_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_jxc_ikip_promotion_task_di(
--   data_id STRING,
--   day STRING,
--   store_code STRING,
--   store_name STRING,
--   store_type STRING,
--   create_cnt STRING,
--   execute_cnt STRING,
--   order_time STRING,
--   order STRING,
--   adb_time STRING,
--   data_time DATETIME,
--   etl_time DATETIME
-- )
-- COMMENT "动促活动表"
-- PARTITIONED BY (ds STRING)