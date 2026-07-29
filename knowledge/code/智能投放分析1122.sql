set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num,bill.ds
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241025'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY bill.ds,st.store_code,st.store_name,st.real_tabs_num)，
dc_ftl as (
    select 
    store_name,ds,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl,sum(disperse_num)/AVG(real_tabs_num) as walker_ftl,sum(xs_tfl) as total_real_tfl,
    sum(candidate) as total_cana,
    sum(if(empty_tab>0 and candidate>0,1,0)) as 空桌候补量,
    sum(if(empty_tab>0 and candidate>0,1,0))/COUNT(1) as 空桌候补率,
    sum(empty_tab) as empty_tab

    from alg_prd.dwd_put_in_foundation_di 
    where ds>='20241025'
    and time in (11,12,13,18,19,20)
    GROUP BY store_name,ds
)
,
tfl_recommend as (
    SELECT ds,store_name,sum(xs_tfl_recommend) as tfl_recommend,
    sum(forecast_disperse_num) as forecast_disperse_num ,
    sum(disperse_num) as disperse_num,
    sum(empty_tab) as empty_tab
    from(
SELECT a.*,b.xs_tfl as xs_tfl_recommend,c.disperse_num as forecast_disperse_num from(
SELECT b.*,to_char(
    date_sub(
      from_unixtime(unix_timestamp(adb_time, 'yyyyMMdd')),
      1
    ),
    'yyyyMMdd'
  ) AS ds_sub_1
FROM alg_prd.dwd_put_in_foundation_di b
WHERE ds>=20241101 and store_name IN ('南京十三店','南京十七店','北京七十三店')) a
left JOIN alg_prd.ads_put_in_foundation_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity
where a.time in (11,12,13,18,19,20)) GROUP BY ds,store_name
)
,
dw_time as (
    select ds,store_name,avg(UNIX_TIMESTAMP(call_time) - UNIX_TIMESTAMP(from_unixtime(unix_timestamp(data_create_time, 'yyyy-MM-dd HH:mm:ss')))) as avg_wait_time 
from edw_prd.dwd_trd_row_num_di where ds>='20241025'
and HOUR(data_create_time) IN (11,12,13,18,19,20)
GROUP BY ds,store_name
)
SELECT a.*,b.empty_tab,b.dc_ftl,b.total_cana,b.空桌候补量,b.空桌候补率,b.total_real_tfl,c.avg_wait_time,d.tfl_recommend,d.forecast_disperse_num,d.disperse_num
from ftl a 
left JOIN dc_ftl b on a.store_name = b.store_name and a.ds=b.ds
left JOIN dw_time c ON a.store_name = c.store_name AND a.ds = c.ds
left JOIN tfl_recommend d ON a.store_name = d.store_name AND a.ds = d.ds
where a.store_name in ("北京五十三店", "南京二十六店", "南京三十店","北京七十三店", "南京十七店", "南京十三店")
;

-- set odps.sql.hive.compatible=true;
-- with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num,bill.ds
--         ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl -- 天翻台率
--     FROM edw_prd.dwd_trd_pos_bill_di AS bill
--     JOIN cmdm.dim_pub_store_basic AS st
--     ON bill.store_code = st.store_code
--     AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--     WHERE bill.ds >= '20241025'
--     AND bill.pay_status = 2  
--     AND bill.sales_mode = 1
--     AND bill.person_cou > 0
--     AND st.store_type = '大陆'
--     and bill_origin_money>0
--     --AND store_name = '天津六店'
--     GROUP BY bill.ds,st.store_code,st.store_name,st.real_tabs_num);

SELECT
  HOUR(bill_time),bill_time
 FROM edw_prd.dwd_trd_pos_bill_di
 WHERE ds = '20241121' limit 100;

set odps.sql.hive.compatible=true;
SELECT ds,store_name,sum(xs_tfl_recommend) as tfl_recommend,sum(forecast_disperse_num) as forecast_disperse_num ,sum(disperse_num) as disperse_num from(
SELECT a.*,b.xs_tfl as xs_tfl_recommend,c.disperse_num as forecast_disperse_num from(
SELECT b.*,to_char(
    date_sub(
      from_unixtime(unix_timestamp(adb_time, 'yyyyMMdd')),
      1
    ),
    'yyyyMMdd'
  ) AS ds_sub_1
FROM alg_prd.dwd_put_in_foundation_di b
WHERE ds>=20241101 and store_name IN ('南京十三店','南京十七店','北京七十三店')) a
left JOIN alg_prd.ads_put_in_foundation_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity
where a.time in (11,12,13,18,19,20)) GROUP BY ds,store_name;


select * from alg_prd.dwd_put_in_foundation_di 
where ds>='20241104' and store_name='南京十七店';

select * from alg_prd.dwd_put_in_foundation_di 
where ds='20241103' and adb_time='20241103' and store_name='南京十七店';

select * from alg_prd.dwd_put_in_foundation_di 
where ds='20241110' and adb_time='20241110' and store_name='南京十七店';

select * from alg_prd.dwd_put_in_foundation_di 
where ds='20241110';

set odps.sql.hive.compatible=true;
with tfl_recommend as (
    SELECT ds,a1,store_name,sum(empty_tab) as empty_tab,sum(xs_tfl_recommend) as tfl_recommend,sum(forecast_disperse_num) as forecast_disperse_num ,sum(disperse_num) as disperse_num from(
SELECT a.*,b.adb_time as a1,b.xs_tfl as xs_tfl_recommend,c.disperse_num as forecast_disperse_num from(
SELECT b.*,to_char(
    date_sub(
      from_unixtime(unix_timestamp(adb_time, 'yyyyMMdd')),
      1
    ),
    'yyyyMMdd'
  ) AS ds_sub_1
FROM alg_prd.dwd_put_in_foundation_di b
WHERE ds>=20241101 and store_name IN ('南京十三店','南京十七店','北京七十三店')) a
left JOIN alg_prd.ads_put_in_foundation_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity) 
GROUP BY ds,a1,store_name
)
SELECT * from tfl_recommend;

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241025'
    and bill.ds<='20241031'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241101'
    and bill.ds<='20241107'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';
---

set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241025'
    and bill.ds<='20241031'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0

    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241101'
    and bill.ds<='20241107'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';





set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241025'
    and bill.ds<='20241031'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) not IN (11,12,13,18,19,20)
    and HOUR(open_time) not IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241101'
    and bill.ds<='20241107'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) not IN (11,12,13,18,19,20)
    and HOUR(open_time) not IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name='北京十七店';
--- 

SELECT
  stand_shop_id,
  store_code,
  store_name,
  number_name,
  market_type,
  start_date,
  end_time,
  phone_number,
  number_status,
  random,
  orderby_number,
  number_source,
  sectiontable_name,
  receive_sms,
  cross_market,
  initial_value,
  interval,
  line_up,
  upper_limit,
  interval_num,
  reserve_num,
  number_type,
  person_number,
  rownum_id,
  table_id,
  member_id,
  shop_id,
  table_type_id,
  shop_country,
  customer_name,
  customer_level,
  data_creater,
  data_create_time,
  data_editor,
  data_editor_time,
  open_id,
  cater_order_id,
  call_time,
  ds
 FROM edw_prd.dwd_trd_row_num_di
 WHERE ds = '20241209';