drop table if EXISTS alg_prd_dev.dwd_put_in_foundation_forecast;
CREATE table IF NOT EXISTS alg_prd_dev.dwd_put_in_foundation_forecast as 
SELECT
  adb_time,
  a.store_code,
--   store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds
 FROM alg_prd.dwd_put_in_foundation_di a
 WHERE ds >= '20240801' and ds<='${bizdate}' and store_name LIKE "%北京%";


drop table if EXISTS alg_prd_dev.dwd_put_in_foundation_forecast_valid;
CREATE table IF NOT EXISTS alg_prd_dev.dwd_put_in_foundation_forecast_valid as 
SELECT
  adb_time,
  a.store_code,
--   store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds
 FROM alg_prd.dwd_put_in_foundation_di a
 WHERE ds>'${bizdate}' and store_name LIKE "%北京%" ;
-- drop table if EXISTS alg_prd_dev.dwd_put_in_foundation_di_20240911;
-- CREATE table IF NOT EXISTS alg_prd_dev.dwd_put_in_foundation_di_20240911 as 
-- SELECT
--   adb_time,
--   a.store_code,
--   store_name,
--   time,
--   real_tabs_num,
--   capacity,
--   total_table,
--   busi_table_cou,
--   busi_table_rate,
--   pre_num,
--   pre_store_num,
--   pre_store_trade_num,
--   max_tab_num,
--   disperse_num,
--   empty_tab,
--   candidate,
--   candidate_success,
--   candidate_fail,
--   user_cancel,
--   ftl,
--   ds
--  FROM alg_prd.dwd_put_in_foundation_di a
--  left JOIN 
--  ( SELECT a.store_code,b.消费数/(a.tabs_num*b.天数) as ttl_table_rate from cmdm.dim_pub_store_basic a 
--  left JOIN ( SELECT store_code,count(1) as 消费数,count(DISTINCT ds) as 天数 FROM edw_prd.dwd_trd_pos_bill_di 
--  where ds>20240903 and sales_mode=1 and pay_status=2 GROUP BY store_code) b
--  on a.store_code=b.store_code 
--  where a.ds=MAX_PT("cmdm.dim_pub_store_basic")
--  ) b on a.store_code=b.store_code
--  WHERE ds >= '20240902' and ds<='20240911';

drop table if EXISTS alg_prd_dev.dwd_put_in_foundation_forecast_result;
CREATE table IF NOT EXISTS alg_prd_dev.dwd_put_in_foundation_forecast_result as 
SELECT
  forecast_date,
  a.store_code,
  time,
 case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  disperse_num,
  open_time,
  reserve_num,
  ds
 FROM alg_prd.ods_forecast_put_in_foundation_di a
  left JOIN (SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,
  store_name) b
 ON  a.store_code = b.store_code
 WHERE a.ds = '${bizdate}' and b.store_name LIKE "%北京%";


SELECT * from alg_prd_dev.dwd_put_in_foundation_forecast_result;

select COUNT(1) from alg_prd_dev.dwd_put_in_foundation_forecast;

