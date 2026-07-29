--odps sql 
--********************************************************************--
--创建时间:2024-03-28 09:52:51
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE alg_prd.dim_ya_log AS 
SELECT *
FROM cmdm.dim_date_ya
;

TRUNCATE TABLE cmdm_dev.dim_date_ya;


INSERT INTO cmdm_dev.dim_date_ya
SELECT *
FROM cmdm.dim_date_ya
WHERE REPLACE(SUBSTR(date_time,1,10),'-','') NOT IN ('20240401','20240402','20240403','20240404','20240405','20240406')
;


INSERT INTO cmdm_dev.dim_date_ya
SELECT date_key,
  date_time,
  calendar_year,
  is_first_half_year,
  half_year_name,
  is_leap_year,
  quarter_of_year,
  quarter_name,
  month_of_year,
  month_of_year_name,
  week_of_year,
  day_of_week,
  day_of_week_name,
  day_of_month,
  day_of_year,
  is_last_day_of_month,
  is_weekend,
  is_holiday,
  lunar_date,
  is_solar_term,
  solar_term_name,
  is_working_day,
  1 AS holiday_type,
  other_holiday_type
FROM cmdm.dim_date_ya
WHERE REPLACE(SUBSTR(date_time,1,10),'-','') IN ('20240401','20240402','20240403')
;

INSERT INTO cmdm_dev.dim_date_ya
SELECT date_key,
  date_time,
  calendar_year,
  is_first_half_year,
  half_year_name,
  is_leap_year,
  quarter_of_year,
  quarter_name,
  month_of_year,
  month_of_year_name,
  week_of_year,
  day_of_week,
  day_of_week_name,
  day_of_month,
  day_of_year,
  is_last_day_of_month,
  is_weekend,
  is_holiday,
  lunar_date,
  is_solar_term,
  solar_term_name,
  is_working_day,
  3 AS holiday_type,
  other_holiday_type
FROM cmdm.dim_date_ya
WHERE REPLACE(SUBSTR(date_time,1,10),'-','') IN ('20240404','20240405','20240406')
;

SELECT *
FROM cmdm_dev.dim_date_ya
;


--最终插入
TRUNCATE TABLE cmdm.dim_date_ya;


INSERT INTO cmdm.dim_date_ya
SELECT *
FROM cmdm_dev.dim_date_ya
;


SELECT *
FROM cmdm.dim_date_ya
;











-------添加菜品权重模型

--INSERT INTO alg_prd.ods_forecast_model_priority PARTITION (type='forecast_dish')
SELECT '53' AS priority,
       'dish_new_v2' AS source
;

select *
from alg_prd.ods_forecast_model_priority
where type='forecast_dish'