drop table if EXISTS alg_prd_dev.dwd_put_in_foundation_di_20240911;
CREATE table IF NOT EXISTS alg_prd_dev.dwd_put_in_foundation_di_20240911 as 
SELECT
  adb_time,
  a.store_code,
  store_name,
  time,
  real_tabs_num,
  capacity,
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
  ds
 FROM alg_prd.dwd_put_in_foundation_di a
 left JOIN 
 ( SELECT a.store_code,b.消费数/(a.tabs_num*b.天数) as ttl_table_rate from cmdm.dim_pub_store_basic a 
 left JOIN ( SELECT store_code,count(1) as 消费数,count(DISTINCT ds) as 天数 FROM edw_prd.dwd_trd_pos_bill_di 
 where ds>20240903 and sales_mode=1 and pay_status=2 GROUP BY store_code) b
 on a.store_code=b.store_code 
 where a.ds=MAX_PT("cmdm.dim_pub_store_basic")
 ) b on a.store_code=b.store_code
 WHERE ds >= '20240902' and ds<='20240911';

select DISTINCT capacity from alg_prd_dev.dwd_put_in_foundation_di_20240911;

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
 WHERE ds >= '20230801';


 SELECT a.store_code,b.消费数/(a.tabs_num*b.天数) as 翻台率 from cmdm.dim_pub_store_basic a 
 left JOIN ( SELECT store_code,count(1) as 消费数,count(DISTINCT ds) as 天数 FROM edw_prd.dwd_trd_pos_bill_di 
 where ds>20240903 and sales_mode=1 and pay_status=2 GROUP BY store_code) b
 on a.store_code=b.store_code 
 where a.ds=MAX_PT("cmdm.dim_pub_store_basic");

 SELECT store_code,store_name,count(1) as 消费数 FROM edw_prd.dwd_trd_pos_bill_di 
 where ds>20240903 and sales_mode=1 and pay_status=2 GROUP BY store_code,store_name;

 SELECT *  FROM edw_prd.dwd_trd_pos_bill_di 
 where ds>20240903;

 select distinct capacity FROM alg_prd.dwd_put_in_foundation_di a where ds >= '20240902' and ds<='20240911';


 SELECT
  store_code,
  store_name,
  store_type,
  zone_id,
  zone_name,
  country_name,
  province_name,
  city_name,
  store_nickname,
  store_no,
  pos_store_id,
  wis_store_id,
  mj_store_id,
  dw_store_id,
  etl_date,
  latitude,
  longitude,
  time_zone,
  is_time_diff,
  paygroup_code,
  store_telephone,
  store_email,
  coach_id,
  coach_name,
  manager_id,
  manager_name,
  manager_phone,
  seat_num,
  tabs_num,
  store_old_name,
  store_all_name,
  oa_trial_date,
  oa_formal_date,
  bus_open_date,
  formal_open_date,
  bak_1,
  bak_2,
  bak_3,
  bak_4,
  bak_5,
  bak_6,
  bak_7,
  bak_8,
  bak_9,
  store_address,
  store_area_size,
  area_level,
  store_city_name,
  store_ip,
  sap_store_id,
  sap_store_name,
  store_number,
  store_status_code,
  store_status_name,
  pos_first_date,
  store_close_date,
  manager_region_id,
  manager_region_name,
  manager_fmy_id,
  manager_fmy_name,
  curr_code,
  sap_store_code,
  bak2,
  real_seat_num,
  real_tabs_num,
  bed_num,
  bak3,
  znrs_store_id,
  pro_id,
  pro_name,
  area_city_id,
  area_city_name,
  country_code,
  before_trans_tabs_num,
  ps_store_code,
  ps_store_name,
  ds
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20240918' and store_name='北京六店';

 set odps.sql.hive.compatible=true;
SELECT
  store_code,
  store_name,
  table_allowance as 投放量,
  table_type as 桌型,
  position,
from_unixtime(unix_timestamp(concat(ds, ' ', start_time_str), 'yyyyMMdd HH:mm')) as  start_time,
 from_unixtime(unix_timestamp(concat(ds, ' ', end_time_str), 'yyyyMMdd HH:mm')) as  end_time ,
  time_slot as 投放时间段,
  template_type as 模板类型,
  total_table as 总桌数参考,
  priority_level as 会员等级,
  ds
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds = '20240901';


--- 
set odps.sql.hive.compatible=true;
with table1 as (
SELECT   store_code,
  store_name,
  month1,AVG(dc_ftl) as dc_ftl
   from (
SELECT      
adb_time,
  store_code,
  store_name,
  month(from_unixtime(unix_timestamp(cast(ds as string), 'yyyyMMdd'))) as month1,
  dc_ftl
 from(
SELECT
  adb_time,
  ds,
  store_code,
  store_name,
  real_tabs_num,
  sum(pre_store_num) as pre_store_num,
  sum(pre_store_num)/real_tabs_num as dc_ftl
 FROM alg_prd.dwd_put_in_foundation_di WHERE ds>=20240101 AND  store_name LIKE "%北京%"
  GROUP BY   adb_time,
  store_code,
  store_name,real_tabs_num,ds)) GROUP BY  store_code,
  store_name,
  month1),

--- 空桌候补率
table2 as (SELECT
  month1,
  store_code,
  store_name,
  real_tabs_num,
  sum(if((empty_tab>0 and candidate>0),1,0))/count(1) as 空桌候补率,
  sum(if((empty_tab>0 and candidate>0),1,0)) as 空桌候补数,
  count(1) as 总数
 FROM (select * ,  month(from_unixtime(unix_timestamp(cast(ds as string), 'yyyyMMdd'))) as month1 from alg_prd.dwd_put_in_foundation_di WHERE ds>=20240101 AND  store_name LIKE "%北京%")
 GROUP BY   month1,
  store_code,
  store_name,
  real_tabs_num),

table3 as (SELECT DISTINCT * from (
select store_name,ftl,  month(from_unixtime(unix_timestamp(cast(ds as string), 'yyyyMMdd'))) as month1 from alg_prd.dwd_put_in_foundation_di WHERE ds>=20240101 AND  store_name LIKE "%北京%" and ds in (
select max(ds) from(
select * ,  month(from_unixtime(unix_timestamp(cast(ds as string), 'yyyyMMdd'))) as month1 from alg_prd.dwd_put_in_foundation_di WHERE ds>=20240101 AND  store_name LIKE "%北京%") GROUP BY month1))
)
select a.*,b.空桌候补率, c.ftl FROM table1 a 
left JOIN  table2 b on a.store_name=b.store_name and a.month1 = b.month1
left JOIN  table3 c on a.store_name=c.store_name and a.month1 = c.month1;


SELECT
  forecast_date,
  store_code,
  time,
  capacity,
  disperse_num,
  open_time,
  reserve_num,
  ds
 FROM alg_prd.ods_forecast_put_in_foundation_di
 WHERE ds = '20241010';
