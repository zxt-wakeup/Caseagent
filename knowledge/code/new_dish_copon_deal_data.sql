--@exclude_input=volce_cdp.ads_cdp_qiwei_account_relation_df
--@exclude_input=alg_prd_dev.market_of_new_dish_base_data
-- SELECT
--   ys,
--   ms,
--   days1,
--   hs,
--   mbr_id,
--   dish_id,
--   dish_name,
--   ds
--  FROM alg_prd_dev.market_of_new_dish_base_data
--  WHERE ds = '20241021' and ms = 10 and days1 >15; -- 2w人


-- SELECT
--   mdm_dish_id,
--   pos_store_id,
--   store_code,
--   store_name,
--   dish_id,
--   dish_code,
--   dish_name,
--   standard_id,
--   standard_code,
--   standard_name,
--   unit_name,
--   dish_show_name,
--   dish_type,
--   dish_type_parent_code,
--   dish_type_parent_name,
--   dish_type_children_code,
--   dish_type_children_name,
--   dish_short_code,
--   quick_code,
--   dish_unicode,
--   introduction,
--   dish_price,
--   member_price,
--   consumption_rate,
--   ts,
--   is_sale,
--   is_delete,
--   print_type,
--   relate_id,
--   ds
--  FROM cmdm.dim_itm_dish
--  WHERE ds = '20241021';
 -- 或者用户常驻门店、上一次消费门店、
 -- cmdm.dim_pub_store_basic
 -- cmdm.dim_mbr_basic
 -- cmdm.dim_itm_dish
 --
--  set odps.sql.hive.compatible=true;
-- SELECT from_unixtime(unix_timestamp(concat(ys, '-', ms, '-', days1, ' ', hs), 'yyyy-MM-dd HH')) as datetime
--  FROM alg_prd_dev.market_of_new_dish_base_data
--  WHERE ds = '20241021' and ms = 10 and days1 >15; 
 --
DROP TABLE if EXISTS alg_prd_dev.new_dish_copon_deal_data;
set odps.sql.hive.compatible=true;
CREATE table if not EXISTS alg_prd_dev.new_dish_copon_deal_data AS 
with target_user as (
SELECT   ys,
  ms,
  days1,
  hs,
  mbr_id,
  dish_id,
  dish_name ,
  from_unixtime(unix_timestamp(concat(ys, '-', ms, '-', days1, ' ', hs), 'yyyy-MM-dd HH')) as click_time
FROM alg_prd_dev.market_of_new_dish_base_data b
WHERE b.ds = '20241021' and b.ms>=9 and b.ds>=23
),
 table1 as (
 SELECT mbr_id,store_name,store_code,count(1) as expense_times from (
 SELECT a.mbr_id,a.store_name,a.store_code from edw_prd.dws_mbr_pos_bill_di a where a.ds > '${s_time}'
 and EXISTS  (SELECT 1  FROM target_user b
 WHERE  a.mbr_id = b.mbr_id )) GROUP BY mbr_id,store_code,store_name)
 ,
  table2 as (
SELECT mbr_id,max(bill_time) as last_expense_time from (
 SELECT a.mbr_id,a.store_name,a.store_code,a.bill_time from edw_prd.dws_mbr_pos_bill_di a where a.ds >'${s_time}'
 and EXISTS  (SELECT 1  FROM target_user b
 WHERE  a.mbr_id = b.mbr_id )) GROUP BY mbr_id)
 ,
RankedExpenses AS (
  SELECT
    mbr_id,
    store_name,
    store_code,
    expense_times,
    ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY expense_times DESC) AS rn
  FROM
    table1
),
table3 as (
SELECT
  a.mbr_id,
  store_name,
  store_code,
  expense_times,
  b.last_expense_time,
  c.dish_id,
  c.dish_name,
  c.click_time
FROM
  RankedExpenses a 
left JOIN table2 b 
on a.mbr_id  =b.mbr_id
left JOIN target_user c
on a.mbr_id = c.mbr_id
WHERE
  rn = 1),
dish_status as (
SELECT store_code,dish_code,is_sale,is_delete from    cmdm.dim_itm_dish d where d.ds = MAX_PT('cmdm.dim_itm_dish') 
GROUP BY store_code,dish_code,is_sale,is_delete
),
dish_click_sta as (
    SELECT dish_id,count(1) as click_times from table3 GROUP BY dish_id
),
pc as(
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
)

SELECT a.*,d.is_sale,d.is_delete,t.click_times,if(pc.member_id is not null,1,0) as is_qw  from table3 a left JOIN  dish_status d
 on a.store_code = d.store_code and a.dish_id = d.dish_code left JOIN dish_click_sta t on a.dish_id = t.dish_id
 left JOIN pc on pc.member_id = a.mbr_id;

-- 查看明细数据

-- 数据推送
DROP TABLE if EXISTS alg_prd.new_dish_copon_deal_data_end;
set odps.sql.hive.compatible=true;
CREATE table if not EXISTS alg_prd.new_dish_copon_deal_data_end AS 
WITH table1 as(
SELECT * from(
SELECT *,from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss')),current_timestamp() now1,
datediff(current_timestamp(),from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss'))) as df_dis_click,
datediff(current_timestamp(),from_unixtime(unix_timestamp(last_expense_time, 'yyyy-MM-dd HH:mm:ss'))) as df_last_expense_time
FROM alg_prd_dev.new_dish_copon_deal_data where is_sale='Y' and is_delete='N' and click_time>last_expense_time  AND  is_qw=1)  WHERE df_dis_click>=15 and df_last_expense_time>=30)
,table2 as(
SELECT * ,rand() as rand_number from(
SELECT *,    ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY click_times DESC) AS rn
 from (
SELECT * from table1 where is_sale='Y' and is_delete='N' and click_time>last_expense_time))
where rn=1 )
SELECT * from table2;

INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df PARTITION (ds = '${bizdate}')
SELECT * from(
SELECT  mbr_id,dish_name,1 as is_experiment
FROM    alg_prd.new_dish_copon_deal_data_end
where dish_name IN ('呼伦贝尔草原肥牛卷')
UNION
SELECT  mbr_id,dish_name,0 as is_experiment
FROM    alg_prd.new_dish_copon_deal_data_end
where dish_name not IN ('呼伦贝尔草原肥牛卷')
)
;

select * from  volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df where ds='20241031';
-- -- 统计各个菜的情况
-- SELECT dish_name,COUNT(1) from (
-- SELECT *, ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY click_times DESC) AS rn
--  from (
-- SELECT * from alg_prd_dev.new_dish_copon_deal_data where is_sale='Y' and is_delete='N' and click_time>last_expense_time)) where rn = 1 
-- GROUP BY dish_name;

-- --
-- set odps.sql.hive.compatible=true;
-- SELECT * from(
-- SELECT *,from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss')),current_timestamp() now1,
-- datediff(current_timestamp(),from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss'))) as df
-- FROM alg_prd_dev.new_dish_copon_deal_data where is_sale='Y' and is_delete='N' and click_time>last_expense_time and is_qw=1)  WHERE df>30;

-- SELECT
--   mbr_id,
--   coupon_type,
--   ds
--  FROM volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df
--  WHERE ds = '20241022';

--  SELECT  COUNT(1)
-- FROM alg_prd_dev.market_of_new_dish_base_data b
-- WHERE b.ds = '20241021' and b.ms>=9 and b.ds>=23;

-- set odps.sql.hive.compatible=true;
-- WITH table1 as(
-- SELECT * from(
-- SELECT *,from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss')),current_timestamp() now1,
-- datediff(current_timestamp(),from_unixtime(unix_timestamp(click_time, 'yyyy-MM-dd HH:mm:ss'))) as df_dis_click,
-- datediff(current_timestamp(),from_unixtime(unix_timestamp(last_expense_time, 'yyyy-MM-dd HH:mm:ss'))) as df_last_expense_time
-- FROM alg_prd_dev.new_dish_copon_deal_data where is_sale='Y' and is_delete='N'   AND  is_qw=1)  )
-- ,table2 as(
-- SELECT * ,rand() as rand_number from(
-- SELECT *,    ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY click_times DESC) AS rn
--  from (
-- SELECT * from table1 where is_sale='Y' and is_delete='N' ))
-- where rn=1 )
-- SELECT COUNT(1) from table2;
SELECT  COUNT(1)
FROM    alg_prd.new_dish_copon_deal_data_end;