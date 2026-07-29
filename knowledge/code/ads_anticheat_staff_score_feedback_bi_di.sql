--@exclude_input=alg_prd.dws_anticheat_staff_score_di
--odps sql 
--********************************************************************--
--创建时间:2023-07-26 15:53:53
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_anticheat_staff_score_feedback_bi_di PARTITION (ds = ${bizdate})
SELECT
uuid() AS data_id，
 mbr_id,
 mbr_mobile,
 pos_cnt,
 store_name,
 city_name,
 manager_name,
 feishu_id,
 employ_name,
 job_name,
 hire_date,
 employ_phone,
 approval_code,
 node_id,
 instance_code,
 feedback,
 comment,
getdate() AS etl_time,
TO_DATE('${bizdate}','yyyymmdd') AS adb_time,
 store_type,
 type
FROM alg_prd.dws_anticheat_staff_score_di
WHERE ds = ${bizdate}

--CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_anticheat_staff_score_feedback_bi_di (
--    data_id STRING COMMENT "",
--    mbr_id STRING COMMENT "",
--    mbr_mobile STRING COMMENT "",
--    pos_cnt STRING COMMENT "结账次数",
--    store_name STRING COMMENT "",
--    city_name STRING COMMENT "",
--    manager_name STRING COMMENT "经理名称",
--    feishu_id STRING COMMENT "飞书open_id",
--    employ_name STRING COMMENT "",
--    job_name STRING COMMENT "",
--    hire_date STRING COMMENT "入职时间",
--    employ_phone STRING COMMENT "员工手机号",
--    approval_code STRING COMMENT "审批定义码",
--    node_id STRING COMMENT "审批节点码",
--    instance_code STRING COMMENT "审批实例码",
--    feedback STRING COMMENT "审批状态",
--    comment STRING COMMENT "审批意见",
--    etl_time datetime COMMENT "写入时间",
--    adb_time datetime COMMENT "业务时间"
--)
--COMMENT '疑似员工积分推bi'
--PARTITIONED BY (ds STRING);

--增加字段
--alter table alg_prd_dev.ads_anticheat_staff_score_feedback_bi_di 
--  add columns (store_type STRING COMMENT '门店类型',
--  type STRING COMMENT '类型' 
--  )