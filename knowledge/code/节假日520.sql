
SELECT *
FROM cmdm.dim_date_ya
;

SELECT *
FROM cmdm_dev.dim_date_ya
;

truncate table cmdm_dev.dim_date_ya;

INSERT INTO cmdm_dev.dim_date_ya
SELECT
  date_key,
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
  holiday_type,
  other_holiday_type
 FROM cmdm.dim_date_ya
;

---
SELECT *
FROM cmdm_dev.dim_date_ya
;
--
truncate table cmdm.dim_date_ya;



INSERT INTO cmdm.dim_date_ya
SELECT
  date_key,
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
  holiday_type,
  other_holiday_type
 FROM cmdm_dev.dim_date_ya
WHERE REPLACE(SUBSTR(date_time,1,10),'-','') NOT IN ('20240214','20240520')
union all
SELECT
  date_key,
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
  1 AS is_holiday,
  lunar_date,
  is_solar_term,
  solar_term_name,
  is_working_day,
  holiday_type,
  3 AS other_holiday_type
 FROM cmdm_dev.dim_date_ya
WHERE REPLACE(SUBSTR(date_time,1,10),'-','') IN ('20240214','20240520')
;


SELECT *
FROM cmdm.dim_date_ya
;



