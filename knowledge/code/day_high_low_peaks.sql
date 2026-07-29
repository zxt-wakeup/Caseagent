--odps sql 
--********************************************************************--
--创建时间:2025-02-18 14:48:35
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


CREATE TABLE IF NOT EXISTS alg_prd_dev.day_high_low_peaks(
	date_time STRING COMMENT '日历日期',
	 is_working_day STRING COMMENT '0低峰1高峰2节假日') 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='高低峰基础数据');
CREATE TABLE IF NOT EXISTS alg_prd.day_high_low_peaks(
	date_time STRING COMMENT '日历日期',
	 is_working_day STRING COMMENT '0低峰1高峰2节假日') 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='高低峰基础数据');

--holiday_type=1为工作，低峰
INSERT INTO alg_prd.day_high_low_peaks
SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_time
     ,CASE WHEN (is_holiday = '1' OR REPLACE(SUBSTR(date_time,1,10),'-','') IN ('20251231')) AND REPLACE(SUBSTR(date_time,1,10),'-','') NOT IN ('20250128') THEN '2'
           WHEN (day_of_week IN ('5','6','7') OR REPLACE(SUBSTR(date_time,1,10),'-','') IN ('20250124','20250127','20250403','20250430','20250530','20250930')) 
                AND REPLACE(SUBSTR(date_time,1,10),'-','') NOT IN ('20250126','20250205','20250207','20250427','20250928','20251010') THEN '1'
            ELSE 0 END AS is_working_day
FROM cmdm.dim_date_ya
WHERE SUBSTR(date_time,1,4) = '2025'
;