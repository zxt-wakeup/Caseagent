-- SELECT
--   remark,
--   activity_id,
--   activity_time,
--   activity_type,
--   activity_status,
--   sys_name,
--   activity_create_time,
--   benefit_type,
--   template_id,
--   benefit_name,
--   template_note,
--   template_type,
--   template_remark,
--   template_product,
--   template_store,
--   template_creator,
--   template_create_time,
--   template_status,
--   template_efftive_time,
--   mbr_id,
--   coupon_code,
--   coupon_type,
--   coupon_name,
--   coupon_price,
--   channel,
--   send_time,
--   is_available,
--   is_benefit_record,
--   is_hx,
--   verify,
--   hx_shop_id,
--   verifi_time,
--   check_code,
--   discount_price,
--   verify_reduce_money,
--   note,
--   start_time,
--   effective_start_time,
--   effective_end_time,
--   effective_duration,
--   cdp_id,
--   activity_parent_type,
--   template_name,
--   activity_department,
--   deliver_type,
--   ds
--  FROM edw_prd.dwd_mbr_new_coupon_record_df
--  WHERE ds = '20241030'; 

--  SELECT
-- template_type
--  FROM edw_prd.dwd_mbr_new_coupon_record_df
--  WHERE ds = '20241030' GROUP BY template_type; 


--  --- 
-- SELECT *
-- FROM edw_prd.dwd_mbr_new_coupon_record_df
-- WHERE ds = '20241030' and template_type='满减券'; 

-- --- 
-- select * from alg_prd.ads_put_in_foundation_di where ds='20241030';

-- --- 预计交货日期
-- SELECT
--   *
--  FROM alg_prd.ads_algo_material_recommend_check_df
--  WHERE ds = '2024102915' and deliver_date='20241030' and store_name = '福州十一店';



---- 获取短信历史投放的人群
create table if not EXISTS alg_prd_dev.history_targe_user_message_08 as 
WITH   table0 as (
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1005556, 1005555, 1005554, 1005548, 1005553, 1005552, 1005308, 1005309, 1005310, 1005311, 1005312, 1005313) and ds >20240810 and ds<20240901
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid)
select * from(select mbr_id from table0 GROUP BY mbr_id);

SELECT COUNT(1) from alg_prd_dev.history_targe_user_message_08;

--- 关联券表
drop TABLE if EXISTS alg_prd_dev.history_targe_user_message_08_linshi1;
create table if not EXISTS alg_prd_dev.history_targe_user_message_08_linshi1 as 
SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = '20240830'and send_time>'2024-08-01 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_08 b where a.mbr_id = b.mbr_id)
and remark LIKE "增长中心-会员部-会员运营组-总部发起%"; 
---


---- 获取短信历史投放的人群




--- 3242727
 select count(1) from  alg_prd_dev.history_targe_user_message_08_linshi1;
---- 3138189
select count(1) from  alg_prd_dev.history_targe_user_message_08_linshi1 where remark LIKE "增长中心-会员部-会员运营组-总部发起%";

--- is_hx	_c1
-- N	3195157
-- Y	47570
---- 
select is_hx,COUNT(1) from  alg_prd_dev.history_targe_user_message_08_linshi1 GROUP BY is_hx;
---
select * from  alg_prd_dev.history_targe_user_message_08_linshi1 where is_hx='Y';
---- 
select  coupon_name from  alg_prd_dev.history_targe_user_message_08_linshi1 GROUP BY coupon_name;

---- 
select  benefit_name,coupon_name,count(1) from  alg_prd_dev.history_targe_user_message_08_linshi1 GROUP BY benefit_name,coupon_name;
--- 
-- set odps.sql.hive.compatible=true;
-- SELECT ds,COUNT(1) from(
-- SELECT substr(from_unixtime(unix_timestamp(send_time, 'yyyy-MM-dd HH:mm:ss')),1,10) as ds
-- FROM  alg_prd_dev.history_targe_user_message_08_linshi1) GROUP BY ds;


-- set odps.sql.hive.compatible=true;
-- SELECT * from(
-- SELECT a.*,substr(from_unixtime(unix_timestamp(send_time, 'yyyy-MM-dd HH:mm:ss')),1,10) as ds1
-- FROM  alg_prd_dev.history_targe_user_message_08_linshi1 a) where ds1 = '2024-07-02';

-- set odps.sql.hive.compatible=true;
-- SELECT * from(
-- SELECT a.*,substr(from_unixtime(unix_timestamp(send_time, 'yyyy-MM-dd HH:mm:ss')),1,10) as ds1
-- FROM  alg_prd_dev.history_targe_user_message_08_linshi1 a) where ds1 = '2024-07-03';

-- set odps.sql.hive.compatible=true;
-- SELECT * from(
-- SELECT a.*,substr(from_unixtime(unix_timestamp(send_time, 'yyyy-MM-dd HH:mm:ss')),1,10) as ds1
-- FROM  alg_prd_dev.history_targe_user_message_08_linshi1 a) where ds1 = '2024-07-18';
-- T = 1, L = 1 3w
DROP table if EXISTS history_targe_user_message_08_linshi_sample;
set odps.sql.hive.compatible=true;
CREATE TABLE if not EXISTS history_targe_user_message_08_linshi_sample AS 
with table1 as (
select mbr_id,replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date,1 as T,1 as L
from  alg_prd_dev.history_targe_user_message_08_linshi1 where remark LIKE "增长中心-会员部-会员运营组-总部发起%"
and is_hx = 'Y'),
--- T = 1,L =  0 （去除8 - 9月出单的用户） 311w
table2 as(
SELECT mbr_id,use_data_date,1 as T,0 as L from (
select a.*,if(b.mbr_id is not null,1,0) is_xf,replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date
from  alg_prd_dev.history_targe_user_message_08_linshi1 a  left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>= 20240801 and ds<=20240901) b 
on a.mbr_id =b.mbr_id
where a.remark LIKE "增长中心-会员部-会员运营组-总部发起%"
and is_hx = 'N') where is_xf = 0),
---- T = 0,L = 1 4.8w
table3 as (
SELECT mbr_id,'20240801',0 as T,1 as L from alg_prd_dev.history_targe_user_message_08 b where 
not EXISTS (select 1 FROM edw_prd.dwd_mbr_new_coupon_record_df a WHERE a.ds = '20240830'and a.send_time>'2024-08-01 15:16:53' and a.mbr_id = b.mbr_id) 
and  EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>= 20240801 and c.ds<=20240901 and c.mbr_id = b.mbr_id)),
--- 0 0 198w
table4 as(
SELECT  mbr_id,'20240801',0 as T,0 as L 
 from alg_prd_dev.history_targe_user_message_08 b where not EXISTS (select 1 FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE a.ds = '20240830'and a.send_time>'2024-08-01 15:16:53' and a.mbr_id = b.mbr_id) 
and not EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>= 20240801 and c.ds<=20240901 and c.mbr_id = b.mbr_id))
select * from(
select * from table1
union 
select * from table2
union 
select * from table3
union 
select * from table4
);
--- 统计下
-- SELECT t,l,COUNT(1) from history_targe_user_message_08_linshi_sample GROUP BY t,l;
-- ---773
-- select count(1) from(SELECT mbr_id from history_targe_user_message_08_linshi_sample GROUP BY mbr_id);
-- ---
-- select count(1) from(SELECT mbr_id from history_targe_user_message_08_linshi_sample);

--- 特征拼接
-- select *  from history_targe_user_message_08_linshi_sample;
--- 9月
drop table if EXISTS alg_prd_dev.history_targe_user_message_09;
create table if not EXISTS alg_prd_dev.history_targe_user_message_09 as 
WITH   table0 as (
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN ('1005955', '1005957', '1005959', '1005943', '1005945', '1005947', '1005948', '1005949', '1005951', '1005952',
    '1006118', '1006120', '1006122', '1006124', '1006126', '1006128', '1006130', '1006119', '1006121', '1006123',
    '1006125', '1006127', '1006129', '1006131', '1006334', '1006336', '1006337', '1006338', '1006339', '1006332',
    '1006333', '1006991', '1006993', '1006995', '1006997', '1006999', '1007000', '1007001', '1007002', '1007003',
    '1007004', '1007005', '1007006', '1007007', '1006992', '1006994', '1006996', '1006998', '1007008', '1007008') and ds >20240901 and ds<20241001
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid)
select * from(select mbr_id from table0 GROUP BY mbr_id);

-- SELECT COUNT(1) from alg_prd_dev.history_targe_user_message_09;

--- 关联券表
drop TABLE if EXISTS alg_prd_dev.history_targe_user_message_09_linshi1;
create table if not EXISTS alg_prd_dev.history_targe_user_message_09_linshi1 as 
SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = '20240930'and send_time>'2024-09-01 15:16:53' and EXISTS (select mbr_id from alg_prd_dev.history_targe_user_message_09 b where a.mbr_id = b.mbr_id)
and remark LIKE "增长中心-会员部-会员运营组-总部发起%"; 

DROP table if EXISTS history_targe_user_message_09_linshi_sample;
set odps.sql.hive.compatible=true;
CREATE TABLE if not EXISTS history_targe_user_message_09_linshi_sample AS 
with table1 as (
select mbr_id,replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date,1 as T,1 as L
from  alg_prd_dev.history_targe_user_message_09_linshi1 where remark LIKE "增长中心-会员部-会员运营组-总部发起%"
and is_hx = 'Y'),
--- T = 1,L =  0 （去除8 - 9月出单的用户） 311w
table2 as(
SELECT mbr_id,use_data_date,1 as T,0 as L from (
select a.*,if(b.mbr_id is not null,1,0) is_xf,replace(cast(date_sub(send_time, 1) as STRING ),'-','') as use_data_date
from  alg_prd_dev.history_targe_user_message_09_linshi1 a  left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>= 20240901 and ds<=20241015) b 
on a.mbr_id =b.mbr_id
where a.remark LIKE "增长中心-会员部-会员运营组-总部发起%"
and is_hx = 'N') where is_xf = 0),
---- T = 0,L = 1 4.8w
table3 as (
SELECT mbr_id,'20240901',0 as T,1 as L from alg_prd_dev.history_targe_user_message_09 b where 
not EXISTS (select 1 FROM edw_prd.dwd_mbr_new_coupon_record_df a WHERE a.ds = '20240930'and a.send_time>'2024-09-01 15:16:53' and a.mbr_id = b.mbr_id) 
and  EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>= 20240901 and c.ds<=20241001 and c.mbr_id = b.mbr_id)),
--- 0 0 198w
table4 as(
SELECT  mbr_id,'20240901',0 as T,0 as L 
 from alg_prd_dev.history_targe_user_message_09 b where not EXISTS (select 1 FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE a.ds = '20240930'and a.send_time>'2024-09-01 15:16:53' and a.mbr_id = b.mbr_id) 
and not EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>= 20240901 and c.ds<=20241001 and c.mbr_id = b.mbr_id))
select * from(
select * from table1
union 
select * from table2
union 
select * from table3
union 
select * from table4
);

-- select t,l,COUNT(1) from history_targe_user_message_09_linshi_sample GROUP BY t,l;



--
DROP table IF EXISTS hzy_feature_1112;
create table hzy_feature_1112 as 
SELECT * from (
    SELECT a.mbr_id,a.use_data_date,a.t,a.l, case 
                                when c.mbr_level_name = '红海' then 1
                                when c.mbr_level_name = '银海' THEN  2
                                when c.mbr_level_name = '金海' THEN  3
                                when c.mbr_level_name = '黑海' THEN  4
                                else 5
                                END as mbr_level_name
    ,c.avg_money,c.avg_reduce_money, is_stu,
  is_emp,
  is_hkh,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if(if_silent='是',1,0) as if_silent,
  if(if_lower_price='是',1,0) as if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if(if_awaken='是',1,0) as if_awaken,
  reduce_money_book_pro,
  if(if_silent_1='是',1,0) as if_silent_1,
  if(if_silent_2='是',1,0) as if_silent_2
   from history_targe_user_message_09_linshi_sample  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id  and a.use_data_date = c.ds 
and c.ds in(select use_data_date  from history_targe_user_message_09_linshi_sample GROUP BY use_data_date) where c.is_stu is null and c.is_emp is null and c.is_hkh=0 );

--- 
-- SELECT count(DISTINCT mbr_id) from hzy_feature_1112;
-- SELECT t,l,count(1) from hzy_feature_1112 GROUP BY t,l;


----
DROP table IF EXISTS hzy_feature_1104;
create table hzy_feature_1104 as 
SELECT * from (
    SELECT a.mbr_id,a.use_data_date,a.t,a.l, case 
                                when c.mbr_level_name = '红海' then 1
                                when c.mbr_level_name = '银海' THEN  2
                                when c.mbr_level_name = '金海' THEN  3
                                when c.mbr_level_name = '黑海' THEN  4
                                else 5
                                END as mbr_level_name
    ,c.avg_money,c.avg_reduce_money, is_stu,
  is_emp,
  is_hkh,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if(if_silent='是',1,0) as if_silent,
  if(if_lower_price='是',1,0) as if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if(if_awaken='是',1,0) as if_awaken,
  reduce_money_book_pro,
  if(if_silent_1='是',1,0) as if_silent_1,
  if(if_silent_2='是',1,0) as if_silent_2
   from history_targe_user_message_08_linshi_sample  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id  and a.use_data_date = c.ds 
and c.ds in(select use_data_date  from history_targe_user_message_08_linshi_sample GROUP BY use_data_date)where c.is_stu is null and c.is_emp is null and c.is_hkh=0  );
---
-- select * from edw_prd.dws_mbr_pos_bill_di where ds>= 20240801 and ds<=20240901;
-- --- 
-- SELECT * from hzy_feature_1104;
----
drop table if EXISTS hzy_feature_1112_union;
CREATE table hzy_feature_1112_union as 
SELECT * from(
    select * from hzy_feature_1112
    UNION 
    select * from hzy_feature_1104
);
SELECT * from hzy_feature_1112_union;
-- 
select t,l,count(1) from hzy_feature_1112_union GROUP BY t,l;
--
DROP table if EXISTS hzy_feature_1112_union_sample;
CREATE table hzy_feature_1112_union_sample as 
SELECT a.*, 
d.last_expense_time,
  d.last_m,
  d.last_q,
  d.last_dw,
  d.last_wk,
  d.df_last_expense_time,
  d.city_name,
  d.province_name,
  d.most_fre_m,
  d.m_ar_times,
  d.most_freq_q,
  d.q_ar_times,
  d.most_freq_w,
  d.w_ar_times,
  d.avg_discount,
  d.avg_person,
  d.median_person,
  d.min_account,
  d.max_account,
  d.median_account,
  d.min_reduce,
  d.max_reduce,
  d.median_reduce,
  d.avg_discount_2,
  d.avg_per_discount_2,
  d.avg_per_account_2,
  d.usually_city,
  d.usually_city_times,
  d.is_qw
    from(
    select * from hzy_feature_1112_union where t=1 and l = 0 and RAND()>0.5
    UNION ALL 
    select * from hzy_feature_1112_union where (t=0 or (t=1 and l = 1))
) a
LEFT JOIN  alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and a.use_data_date = d.ds 
and d.ds in(select use_data_date  from hzy_feature_1112_union GROUP BY use_data_date)
;

-- select t,l,count(1) from hzy_feature_1112_union_sample GROUP BY t,l;

-- --
-- SELECT is_qw,COUNT(1) from  alg_prd.dwd_mbr_marketing_model_feature_v1_df 
-- where ds=MAX_PT('alg_prd.dwd_mbr_marketing_model_feature_v1_df') GROUP BY is_qw;
-- ---
-- SELECT * from hzy_feature_1112_union_sample;