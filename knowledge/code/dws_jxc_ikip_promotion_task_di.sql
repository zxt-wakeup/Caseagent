--odps sql 
--********************************************************************--
--创建时间:2023-09-14 17:15:38
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.python.version=cp37; 
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;


WITH data AS (
SELECT
  store_code,
  store_name,
  store_type,
  sum(IF(tag="今日创建",1,0)) AS create_cnt,
  sum(if(if_execute="执行" AND DATEDIFF(CAST(CONCAT('1900-01-01 ',end_time,":00") AS DATETIME ),CAST (CONCAT('1900-01-01 ',push_time,":00") AS DATETIME ),"mi")>5,1,0)) AS execute_cnt,
  CONCAT_WS(',',COLLECT_LIST(CONCAT(push_time,"-",end_time)))  AS order_time
 FROM alg_prd.dwd_jxc_ikip_promotion_task_di
 WHERE ds = ${bizdate} 
 GROUP BY 
  store_code,
  store_name,
  store_type
)

INSERT OVERWRITE TABLE alg_prd.dws_jxc_ikip_promotion_task_di PARTITION (ds = '${bizdate}')

SELECT
  ${bizdate} AS DAY,
  store_code,
  store_name,
  store_type,
  create_cnt,
  execute_cnt,
  order_time,
  udf_Order(order_time) AS order
  FROM data



-- DROP TABLE IF EXISTS alg_prd_dev.dwd_jxc_ikip_promotion_task_di;
-- CREATE TABLE IF NOT EXISTS alg_prd.dws_jxc_ikip_promotion_task_di (
--   day STRING COMMENT '日期' ,
--   store_code STRING COMMENT '门店编码' ,
--   store_name STRING COMMENT '门店名称',
--   store_type STRING COMMENT '门店类型' ,
--   create_cnt STRING COMMENT '创建任务数',
--   execute_cnt STRING COMMENT '执行任务数',
--   order_time STRING COMMENT '任务时间段',
--   order STRING COMMENT '动促累计时长'
-- )
-- COMMENT "动促任务汇总表"
-- PARTITIONED BY (ds STRING)