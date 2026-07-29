--odps sql 
--********************************************************************--
--创建时间:2025-10-22 17:23:10
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_per_emp_detail_df PARTITION(ds='${bizdate}')
SELECT
    employ_id          -- 员工id
    ,employ_name        -- 员工姓名
    ,employ_phone       -- 员工手机号
    ,position_name      -- 职位
    ,empl_status        -- 在职状态
    ,hire_date          -- 入职日期
    ,leave_date         -- 离职日期
    ,GETDATE()  AS etl_time
    ,'' AS adb_time
FROM cmdm.dim_per_emp_staff 
WHERE ds >= '20210101'
    AND is_main_employ = '1'
GROUP BY 
    employ_id,employ_name,employ_phone,position_name,empl_status,hire_date,leave_date

-- SELECT 
--     employ_id  员工id
--     ,employ_name   员工姓名
--     ,employ_phone  员工手机号
--     ,position_name   职位
--     ,empl_status     在职状态
--     ,hire_date       入职日期
--     ,leave_date      离职日期
-- FROM alg_prd.ads_per_emp_detail_df
-- where ds=MAX_PT('alg_prd.ads_per_emp_detail_df') and employ_id=11869470


-- CREATE TABLE IF NOT EXISTS ads_per_emp_detail_df(
-- 	employ_id STRING,
-- 	 employ_name STRING,
-- 	 employ_phone STRING,
-- 	 position_name STRING,
-- 	 empl_status STRING,
-- 	 hire_date DATETIME,
-- 	 leave_date DATETIME,
-- 	 etl_time DATETIME,
-- 	 adb_time STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='每日员工在职离职明细');