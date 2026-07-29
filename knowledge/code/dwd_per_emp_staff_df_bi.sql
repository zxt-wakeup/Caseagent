--odps sql 
--********************************************************************--
--创建时间:2024-09-19 16:20:58
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_per_emp_staff_df_bi PARTITION (ds = '${bizdate}')
SELECT store_code 
                 ,store_name 
                 ,employ_name 
                 ,job_name 
                 ,employ_id 
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
            AND job_name IN ('库管','后堂经理','店经理','大堂经理','值班经理')


--建表
-- set odps.sql.type.system.odps2 = true;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_per_emp_staff_df_bi(
--      store_code STRING COMMENT '门店code',
-- 	 store_name STRING COMMENT '门店名称',
--      employ_name STRING COMMENT '人员姓名',
-- 	 job_name STRING COMMENT '职位',
--      employ_id STRING COMMENT '员工编码'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='库管员工信息');


