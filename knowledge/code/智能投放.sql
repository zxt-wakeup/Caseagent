SELECT
  pos_id,
  store_code,
  store_name,
  open_time,
  bill_time,
  clear_time,
  busi_date,
  bill_no,
  sales_mode,
  table_no,
  time_region,
  time_slot,
  mbr_id,
  mbr_level_name,
  is_new_mbr,
  is_area_room,
  is_empl_dining,
  is_ustu_discount,
  discount_rate,
  busi_table_cou,
  person_cou,
  actual_bill_money,
  store_type,
  etl_time,
  bill_money,
  bill_origin_money,
  account_money,
  reduce_money,
  last_bill_time,
  this_last_interval_days,
  discount_money,
  coupon_money,
  dish_money,
  allowance_money,
  gift_dish_money,
  ignore_money,
  free_charge_money,
  retreat_dish_money,
  gift_card_money,
  is_onsite_dining,
  is_mbr_dining,
  is_broth_ordered,
  table_num_assess,
  early_bill_map,
  ds
 FROM edw_prd.dws_mbr_pos_bill_di
 WHERE ds = '20240904' limit 10;


SELECT
  id,
  start_time,
  end_time,
  priority_name,
  priority_level,
  template_id,
  template_type,
  store_id,
  table_allowance,
  table_shape_id,
  status,
  gmt_create,
  creator_id,
  modifier_id,
  gmt_modify,
  position,
  group_id,
  table_type,
  start_time_str,
  end_time_str,
  etl_flag,
  etl_date,
  etl_time,
  ds
 FROM udi.ods_tydc_available_quantity_time_df
 WHERE ds = '20240909';


-- 时间段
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

--------- 预定量
select sum(if(a.status NOT IN ('7'),1,0)) as 预定量,sum(if(a.status IN ('20','25'),1,0)) as 到店,
sum(if(a.status IN ('20','25'),1,0))/sum(if(a.status NOT IN ('7'),1,0)) as 到店率
from udi.ods_tydc_order_maininfo_di a  
where a.status NOT IN ('7') and a.ds=MAX_PT("udi.ods_tydc_order_maininfo_di") and order_type='1';


--  预定量及 桌型
set odps.sql.hive.compatible=true;
WITH table1 as(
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
 WHERE ds = '20240901'),

table2 as (
SELECT *,CASE WHEN position='1' THEN '包间'
            WHEN dinning_number <= 2 THEN '2人桌'
            WHEN dinning_number <= 4 THEN '4人桌'
            WHEN dinning_number <= 6 THEN '6人桌'
            WHEN dinning_number <= 8 THEN '8人桌'
            WHEN dinning_number > 8 THEN '8人以上桌'
        END as 桌型
         FROM (
select a.store_id,a.store_name,a.customer_key,a.dinning_time,a.dinning_number,a.status,b.position from  udi.ods_tydc_order_maininfo_di a  
left JOIN (select distinct * from (select order_id,position from udi.src_tydc_order_table_df where ds>0)) b on a.order_id=b.order_id 
where a.status NOT IN ('7') and a.ds=MAX_PT("udi.ods_tydc_order_maininfo_di") and order_type='1' and to_date(dinning_time)> DATEADD(current_date(),-700,'dd'))
)
select  * from table2;

----- 关联桌型
SELECT position,COUNT(1) from  (select a.store_id,a.store_name,a.customer_key,a.dinning_time,a.dinning_number,b.position from  udi.ods_tydc_order_maininfo_di a  
left JOIN (select distinct * from (select order_id,position from udi.src_tydc_order_table_df where ds>0)) b on a.order_id=b.order_id 
where a.status NOT IN ('7') and a.ds=MAX_PT("udi.ods_tydc_order_maininfo_di") and order_type='1' and to_date(dinning_time)> DATEADD(current_date(),-700,'dd')) GROUP BY position;

---- 看是否包间
select a.*,b.position from  udi.ods_tydc_order_maininfo_di a  
left JOIN (select distinct * from (select order_id,position from udi.src_tydc_order_table_df where ds>0)) b on a.order_id=b.order_id 
where a.status NOT IN ('7') and a.ds=MAX_PT("udi.ods_tydc_order_maininfo_di") and to_date(dinning_time)> DATEADD(current_date(),-700,'dd')  and order_type='1' and b.position is NULL;

SELECT DATEADD(current_date(),-700,'dd');

select * from udi.src_tydc_order_table_df b  WHERE order_id='XMP0303362022101000441' and ds>0;

SELECT
  pos_id,
  store_code,
  store_name,
  open_time,
  bill_time,
  clear_time,
  busi_date,
  bill_no,
  sales_mode,
  table_no,
  time_region,
  time_slot,
  mbr_id,
  mbr_level_name,
  is_new_mbr,
  is_area_room,
  is_empl_dining,
  is_ustu_discount,
  discount_rate,
  busi_table_cou,
  person_cou,
  actual_bill_money,
  store_type,
  etl_time,
  bill_money,
  bill_origin_money,
  account_money,
  reduce_money,
  last_bill_time,
  this_last_interval_days,
  discount_money,
  coupon_money,
  dish_money,
  allowance_money,
  gift_dish_money,
  ignore_money,
  free_charge_money,
  retreat_dish_money,
  gift_card_money,
  is_onsite_dining,
  is_mbr_dining,
  is_broth_ordered,
  table_num_assess,
  early_bill_map,
  table_num,
  ds
 FROM edw_prd.dws_mbr_pos_bill_di
 WHERE ds = '20240909';


select distinct dinning_number from  udi.ods_tydc_order_maininfo_di a where a.ds=MAX_PT("udi.ods_tydc_order_maininfo_di");

select   table_type,COUNT(1) FROM edw_prd.dwd_pub_tydc_table_launch_di
WHERE ds = '20240901' and position='大厅' GROUP BY table_type;


select min(dinning_time) from udi.ods_tydc_candidate_record_di where ds=MAX_PT("udi.ods_tydc_candidate_record_di");

SELECT store_id AS "门店ID"
      ,capacity AS "最大可做人数"
      ,position AS "是否包间"
FROM udi.ods_tydc_table_shape_df
WHERE ds = MAX_PT('udi.ods_tydc_table_shape_df')
  AND status = 1
  AND total_table IS NOT NULL 
  AND diversion_chair = 0 
;

-- 最大可获取
set odps.sql.hive.compatible=true;

select store_id,index1,桌型,count(桌型) as 候补量,sum(if(candidate_status=1,1,0)) as 候补成功量, sum(if(candidate_status=2,1,0)) as 候补失败量,sum(if(candidate_status=3,1,0)) as 用户取消量 
from (
select 
    store_id,
    '${bizdate}' as busi_day,
    dinning_time,
    hour(dinning_time) as 时段,
    candidate_status,
    '${bizdate}'||hour(dinning_time) as index1,
    CASE   WHEN private_rooms = '1' THEN '包间'
            WHEN table_type_id <= 4 THEN '2~4人桌'
            WHEN table_type_id <= 6 THEN '6人桌'
            WHEN table_type_id <= 8 THEN '8人桌'
            WHEN table_type_id > 8 THEN '8人以上桌'
    END AS "桌型",
    participant_number as 人数 
from udi.ods_tydc_candidate_record_di where ds=MAX_PT("udi.ods_tydc_candidate_record_di")
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT) )
    GROUP BY store_id,index1,桌型;

set odps.sql.hive.compatible=true;
select 
    store_id,
    '${bizdate}' as busi_day,
    dinning_time,
    hour(dinning_time) as 时段,
    '${bizdate}'||hour(dinning_time) as index1,
    CASE   WHEN private_rooms = '1' THEN '包间'
            WHEN table_type_id <= 4 THEN '2~4人桌'
            WHEN table_type_id <= 6 THEN '6人桌'
            WHEN table_type_id <= 8 THEN '8人桌'
            WHEN table_type_id > 8 THEN '8人以上桌'
    END AS "桌型",
    participant_number as 人数 
from udi.ods_tydc_candidate_record_di where ds=MAX_PT("udi.ods_tydc_candidate_record_di")
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT) 
;


-- 候补时间
SELECT
  candidate_status,
    count(candidate_status)
 FROM udi.ods_tydc_candidate_record_di
 WHERE ds = '20240910' GROUP BY candidate_status;


 --- 拿投放量
set odps.sql.hive.compatible=true;
with table1 as(
    SELECT   store_code,store_id,
  store_name, 桌型,start_time,end_time ,sum(投放量) as 投放量 from (
SELECT
  a.store_code,
  b.store_id,
  store_name,
  table_allowance as 投放量,
  table_type,
    CASE   WHEN position = '1' THEN '包间'
            WHEN table_type <= 4 THEN '2~4人桌'
            WHEN table_type <= 6 THEN '6人桌'
            WHEN table_type <= 8 THEN '8人桌'
            WHEN table_type > 8 THEN '8人以上桌'
    END AS "桌型",  position,
from_unixtime(unix_timestamp(concat(ds, ' ', start_time_str), 'yyyyMMdd HH:mm')) as  start_time,
 from_unixtime(unix_timestamp(concat(ds, ' ', end_time_str), 'yyyyMMdd HH:mm')) as  end_time ,
  time_slot as 投放时间段,
  template_type as 模板类型,
  total_table as 总桌数参考,
  priority_level as 会员等级
 FROM edw_prd.dwd_pub_tydc_table_launch_di a 
 left JOIN  (select store_code,store_no as store_id from cmdm.dim_pub_store_basic where ds=MAX_PT("cmdm.dim_pub_store_basic")) b on a.store_code = b.store_code 
 WHERE a.ds = '${bizdate}') GROUP BY store_code,store_id,
  store_name, 桌型,start_time,end_time ),
table2 as (
select 
    store_id,
    '${bizdate}' as busi_day,
    dinning_time,
    hour(dinning_time) as 时段,
    candidate_status,
    '${bizdate}'||hour(dinning_time) as index1,
    CASE   WHEN private_rooms = '1' THEN '包间'
            WHEN table_type_id <= 4 THEN '2~4人桌'
            WHEN table_type_id <= 6 THEN '6人桌'
            WHEN table_type_id <= 8 THEN '8人桌'
            WHEN table_type_id > 8 THEN '8人以上桌'
    END AS "桌型",
    participant_number as 人数
    from udi.ods_tydc_candidate_record_di  a

where ds=MAX_PT("udi.ods_tydc_candidate_record_di")
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
    AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT))

SELECT a.*, b.store_code,b.投放量 as 全时段投放量
 FROM table2 a left JOIN table1 b on a.store_id = b.store_id and a.dinning_time>=b.start_time and a.dinning_time<=b.end_time and a.桌型 = b.桌型;  



SELECT table_type FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds = '${bizdate}' ;


 
SELECT a.* FROM edw_prd.dwd_pub_tydc_table_launch_di a
left join  (select store_code,store_no as store_id from cmdm.dim_pub_store_basic where ds=MAX_PT("cmdm.dim_pub_store_basic")) b on a.store_code = b.store_code 
 WHERE ds = '20240908' and b.store_id='110313';


 SELECT
  folder_name,
  folder_token,
  sheet_name,
  sheet_token,
  etl_time,
  type,
  ds
 FROM alg_prd.ads_algo_material_recommend_check_token_di
 WHERE ds = '20241009';

SELECT
    DISTINCT sheet_id
 FROM alg_prd_dev.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024100913' 
 AND type = 'experiment01';

 SELECT
  json_base,
  hi
 FROM alg_prd.dwd_algo_material_recommend_input_data_di
 WHERE hi = '2024101019'  limit 1000;


 -- 空桌候补
 SELECT
  adb_time,
  store_code,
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
  xs_tfl,
  table_allowance,
  ds
 FROM alg_prd.dwd_put_in_foundation_di
 WHERE ds = '20241008' and store_name='北京十四店' and time>=18 and time<=20
 GROUP BY store_name,time,real_tabs_num
 ;

 --

  -- 空桌候补
 SELECT
store_name,time,real_tabs_num,ds,sum(empty_tab) as 空桌总量,sum(candidate) as 候补总量,sum(xs_tfl) as 总投放量,SUM(max_tab_num) as 最大可承接桌数
 FROM alg_prd.dwd_put_in_foundation_di
 WHERE ds >= '20241008' and store_name='北京二十八店' and time=17
 GROUP BY store_name,time,real_tabs_num,ds
 ;