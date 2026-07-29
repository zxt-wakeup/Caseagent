---- 获取id的最小出现时间做为圈选日期
drop table if exists uat.ai_sale_user_a_314a;
CREATE table uat.ai_sale_user_a_314a as 
with table1 as (
select id,MIN(ds) as ds,COUNT(1) as gp_num from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241201' and id in
                (select id from alg_prd.ai_sale_train_sample_id_test where ds=20250315) 
            GROUP BY id),
mbr1 as (
    select a.id,a.mbr_id,a.ds as quanxuan_day from udi.ods_cdp_segmentations_detail_di_new a
            where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
)
select a.id,a.gp_num,b.mbr_id,b.quanxuan_day from table1 a 
left JOIN mbr1 b on a.id = b.id;

---- 获取人群包实际的发券日期 该人群下 发券最多的那一天
drop table if EXISTS uat.ai_sale_user_a_314b;
CREATE table if not exists uat.ai_sale_user_a_314b as
with table1 as (
    select id,COUNT(1) as count1 from  uat.ai_sale_user_a_314a GROUP BY id
),
table2 as(
SELECT a.id,a.quanxuan_day,c.count1, remark,replace(SUBSTR(b.send_time,1,10),'-','') as s_time,COUNT(1) as times from  uat.ai_sale_user_a_314a a
 left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20250301 and replace(SUBSTR(send_time,1,10),'-','')>=20241101 and activity_parent_type='精准投放' and remark like"%总部发起%") b 
on a.mbr_id = b.mbr_id
left JOIN table1 c
    ON a.id = c.id
 GROUP BY a.id,c.count1,replace(SUBSTR(b.send_time,1,10),'-',''),a.quanxuan_day,remark)

 SELECT id,quanxuan_day,count1,s_time,times,remark,ROW_NUMBER() OVER (PARTITION BY id ORDER BY times DESC) AS rn from table2;

---
 select * from uat.ai_sale_user_a_314b where rn=1;

--- 对照组 对照组的开始时间，选择为对应实验组的首次出现时间。
DROP table if exists uat.ai_sale_contrast_0314;
CREATE table  uat.ai_sale_contrast_0314 as
with table1 as (
    SELECT  min(a.s_time) as s_time,max(a.s_time) as max_s_time
        ,b.对照组人群包id
FROM    uat.ai_sale_user_a_314b a
LEFT JOIN   (
                SELECT  id
                        ,对照组人群包id
                        ,month
                        ,发券日期
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250315
            ) b
ON      a.id = b.id where a.rn=1 GROUP BY b.对照组人群包id
),
table2 as ( -- 获取对照组开始时间
SELECT  a.id
        ,a.s_time
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
        ,table1.s_time as min_s_time
        ,table1.max_s_time as max_s_time
FROM    uat.ai_sale_user_a_314b a
LEFT JOIN   (
                SELECT  id
                        ,对照组人群包id
                        ,month
                        ,发券日期
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250315
            ) b
ON      a.id = b.id
left JOIN table1 on b.对照组人群包id = table1.对照组人群包id
 where a.rn=1),

con_start as ( -- 获取人群包得首次出现ds
select id,MIN(ds) as ds from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241001' and id in(SELECT  对照组人群包id
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250315 GROUP BY 对照组人群包id) GROUP BY id),
table21 as(--- 对照组id得圈选日期不准确的话 处理
    select a.id
        ,s_time
        ,对照组人群包id
        ,month
        ,发券日期
        ,if(b.ds>min_s_time,b.ds,min_s_time) as min_s_time -- 如果最早的实验组 还没这个人群包就选择
        ,max_s_time
        ,b.ds
        from table2 a left JOIN con_start b on a.对照组人群包id = b.id
),
 table3 as( -- 取出对照组的人群
     select a.对照组人群包id as id,a.min_s_time,b.mbr_id 
     from (select 对照组人群包id,min_s_time from table21 GROUP BY 对照组人群包id,min_s_time) a 
     LEFT JOIN udi.ods_cdp_segmentations_detail_di_new b
ON      a.对照组人群包id = b.id
AND     a.min_s_time = b.ds
AND     b.ds > 20241201 GROUP BY a.对照组人群包id,a.min_s_time,b.mbr_id
 )
,
taable4_01 as(
select id,mbr_id,min_s_time as send_time_day,'' as coupon_type,''as benefit_name,0 as treatment,1 as label
    from (
            SELECT  a.mbr_id
            ,a.min_s_time
            ,a.id
            ,max(c.open_time) as end_time
            ,COUNT(c.open_time) as times
    FROM    table3 a
    LEFT JOIN   (
                    SELECT  *,cast(CAST(send_time as DATE ) as DATETIME ) as send_time1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = 20250301
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                    -- AND     (
                    --             remark LIKE '%总部发起-促活%'
                    --             OR      remark LIKE '%总部发起-沉默%'
                    -- )
                    -- AND     remark NOT LIKE "%私域%"
                    AND     activity_parent_type = '精准投放'
                    -- and remark LIKE '%总部发起%'
                ) b
    ON      a.mbr_id = b.mbr_id
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),-6,'dd') <= b.send_time1 -- 应该得 + 7
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),7,'dd') >= b.send_time1 -- datetime的比较所以得加7
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.min_s_time,'yyyymmdd') -- 发券日开始 看得分区日期
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),6,'dd') -- t+6
    where
        b.mbr_id is null  -- 限制没有精准营销券
        and c.open_time is not null -- 限制消费
    GROUP BY a.id,a.mbr_id,a.min_s_time
        ))
        ,
taable4_00 as(
select id,mbr_id,min_s_time as send_time_day,'' as coupon_type,''as benefit_name,0 as treatment,0 as label 
    from (
            SELECT  a.mbr_id
            ,a.min_s_time
            ,a.id
            ,max(c.open_time) as end_time
            ,COUNT(c.open_time) as times
    FROM    table3 a
    LEFT JOIN   (
                    SELECT  *,cast(CAST(send_time as DATE ) as DATETIME ) as send_time1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = 20250301
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                    -- AND     (
                    --             remark LIKE '%总部发起-促活%'
                    --             OR      remark LIKE '%总部发起-沉默%'
                    -- )
                    -- AND     remark NOT LIKE "%私域%"
                    AND     activity_parent_type = '精准投放'
                    -- and remark LIKE '%总部发起%'
                ) b
    ON      a.mbr_id = b.mbr_id
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),-6,'dd') <= b.send_time1
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),7,'dd') >= b.send_time1
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.min_s_time,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),6,'dd') -- t+6
    where
        b.mbr_id is null  -- 限制没有精准营销券
        and c.open_time is  null -- 限制未消费
    GROUP BY a.id,a.mbr_id,a.min_s_time
        ))
select * from taable4_01
union
select * from taable4_00;

---
select treatment,label,count(1) FROM  uat.ai_sale_experiment_0314_t1 where coupon_type is not null GROUP BY treatment,label;
select treatment,label,count(1) FROM  uat.ai_sale_experiment_0314  where coupon_type is not null GROUP BY treatment,label;





----- 实验组
drop table if exists uat.ai_sale_experiment_0314;
CREATE table  uat.ai_sale_experiment_0314 as
with table2 as (
SELECT  a.id
        ,a.s_time
        ,a.remark
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
FROM    uat.ai_sale_user_a_314b a
LEFT JOIN   (
                SELECT  id
                        ,对照组人群包id
                        ,month
                        ,发券日期
                FROM    alg_prd.ai_sale_train_sample_id_test -- 线下处理的结果表
                WHERE   ds = 20250315
            ) b
ON      a.id = b.id
 where a.rn=1),

 table3 as( -- 取出实验组人群 2.5k
        select a.id as id,a.s_time,a.remark,b.mbr_id 
        from (select id,s_time,remark from table2 GROUP BY id,s_time,remark) a 
        LEFT JOIN udi.ods_cdp_segmentations_detail_di_new b
ON      a.id = b.id
AND     a.s_time = b.ds
AND     b.ds > 20241201 GROUP BY a.id,a.s_time,a.remark,b.mbr_id 
 ),

table4 as ( -- 7天的限制条件
    select a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,b.send_time,
    b.coupon_type,b.benefit_name,max(c.remark),max(c.send_time),
     if(b.is_hx = 'Y' and DATEADD(b.send_time,7,'dd') >= b.verifi_time ,1,0) as theory_hx_status -- 7天内消费才算正样本
            from table3 a 
            left join (SELECT  remark,mbr_id,verifi_time,is_hx,effective_start_time,effective_end_time,send_time
                    ,coupon_type,benefit_name
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101') b
                on a.mbr_id = b.mbr_id and a.s_time = REPLACE(SUBSTR(b.send_time,1,10),'-','')
                and a.remark = b.remark
           left join (SELECT  send_time,remark,mbr_id,activity_parent_type
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101') c
                on a.mbr_id = c.mbr_id and c.send_time>b.send_time and c.send_time<=DATEADD(b.send_time,7,'dd') -- 7天内没重复发券
                and activity_parent_type = '精准投放'
                and a.remark != c.remark
            where  c.remark is null
        GROUP BY a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,b.send_time,
    b.coupon_type,b.benefit_name
)

-- table4 as ( -- 7天的限制条件
--     select a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,b.send_time,
--     b.coupon_type,b.benefit_name,
--      if(b.is_hx = 'Y' and DATEADD(b.send_time,7,'dd') >= b.verifi_time ,1,0) as theory_hx_status -- 7天内消费才算正样本
--             from table3 a 
--             left join (SELECT  remark,mbr_id,verifi_time,is_hx,effective_start_time,effective_end_time,send_time
--                     ,coupon_type,benefit_name
--                     FROM    edw_prd.dwd_mbr_new_coupon_record_df
--                     WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
--                     AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101') b
--                 on a.mbr_id = b.mbr_id and a.s_time = REPLACE(SUBSTR(b.send_time,1,10),'-','')
--                 and a.remark = b.remark

-- )
,
taable4_01 as(
select id,mbr_id,s_time as send_time_day,coupon_type as coupon_type,benefit_name as benefit_name,1 as treatment,1 as label 
    from (
            SELECT  a.mbr_id
            ,a.s_time
            ,a.remark
            ,a.id
            ,a.coupon_type
            ,a.benefit_name
    FROM    table4 a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = 20250301
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                    -- AND     (
                    --             remark LIKE '%总部发起-促活%'
                    --             OR      remark LIKE '%总部发起-沉默%'
                    -- )
                    -- AND     remark NOT LIKE "%私域%"
                    AND     activity_parent_type = '精准投放'
                    -- and remark LIKE '%总部发起%'
                ) b
    ON      a.mbr_id = b.mbr_id
    AND     DATEADD(TO_DATE(a.s_time,'yyyymmdd'),-6,'dd') <= b.send_time
    AND     DATEADD(TO_DATE(a.s_time,'yyyymmdd'),0,'dd') > b.send_time --近七天没有触达
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.s_time,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.s_time,'yyyymmdd'),6,'dd') -- t+6
    where
        b.mbr_id is null 
        -- and a.theory_hx_status = 1 
        and c.mbr_id is not NULL -- 限制消费
        -- 限制核销
        -- 限制没有精准营销券
    GROUP BY  a.mbr_id
            ,a.s_time
            ,a.remark
            ,a.id
            ,a.coupon_type
            ,a.benefit_name
        ))
,
taable4_02 as(
select id,mbr_id,s_time as send_time_day,coupon_type as coupon_type,benefit_name as benefit_name,1 as treatment,0 as label
    from (
            SELECT  a.mbr_id
            ,a.s_time
            ,a.remark
            ,a.id
            ,a.coupon_type
            ,a.benefit_name
    FROM    table4 a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = 20250301
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                    -- AND     (
                    --             remark LIKE '%总部发起-促活%'
                    --             OR      remark LIKE '%总部发起-沉默%'
                    -- )
                    -- AND     remark NOT LIKE "%私域%"
                    AND     activity_parent_type = '精准投放'
                    -- and remark LIKE '%总部发起%'
                ) b
    ON      a.mbr_id = b.mbr_id
    AND     DATEADD(TO_DATE(a.s_time,'yyyymmdd'),-6,'dd') <= b.send_time
    AND     DATEADD(TO_DATE(a.s_time,'yyyymmdd'),0,'dd') > b.send_time --近七天没有触达
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.s_time,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.s_time,'yyyymmdd'),6,'dd') -- t+6
    where
        b.mbr_id is null 
        and a.theory_hx_status = 0 
        and a.is_hx = 'N'  
        and c.open_time is  null -- 限制未消费
        -- 限制核销
        -- 限制没有精准营销券
    GROUP BY  a.mbr_id
            ,a.s_time
            ,a.remark
            ,a.id
            ,a.coupon_type
            ,a.benefit_name
        )
        )
select * from taable4_01
union
select * from taable4_02;




--- 12,1,2 全量数据 跑下全量 后续药采样直接
---- 去重 处理券信息  处理 name信息

select treatment,label,COUNT(1) from uat.ai_sale_experiment_0314 GROUP BY treatment,label;
select treatment,label,COUNT(1) from uat.ai_sale_contrast_0314 GROUP BY treatment,label;


-----
-- DROP table if exists uat.ai_sale_experiment_contrast_union_end0317_all_new;
-- create table uat.ai_sale_experiment_contrast_union_end0317_all_new AS
-- select * from uat.ai_sale_experiment_0314
-- UNION 
-- select * from uat.ai_sale_contrast_0314;
DROP table if exists uat.ai_sale_experiment_contrast_union_end0317_all_new;
create table uat.ai_sale_experiment_contrast_union_end0317_all_new AS
select * from uat.ai_sale_experiment_0314 where (label=1) or(label=0 and RAND()<0.1)
UNION 
select * from uat.ai_sale_contrast_0314 where (label=1) or(label=0 and RAND()<0.1);

---
select treatment,label,COUNT(1) 
from uat.ai_sale_experiment_contrast_union_end0317_all_new GROUP BY treatment,label;


----
DROP table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature;
create table uat.ai_sale_user_id_0317_all_consume_feature as 
WITH id1 as (
    select replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0317_all_new 
    GROUP BY replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-',''))
SELECT a.mbr_id,        
                            case 
                                when c.mbr_level_name = '红海' then 1
                                when c.mbr_level_name = '银海' THEN  2
                                when c.mbr_level_name = '金海' THEN  3
                                when c.mbr_level_name = '黑海' THEN  4
                                else 5
                                END as mbr_level_name
    ,c.avg_money,c.avg_reduce_money, 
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
  if(if_silent_2='是',1,0) as if_silent_2,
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
  d.is_qw,
  a.send_time_day,
  a.coupon_type,
  a.treatment,
  a.label
   from (select *,replace(SUBSTR(DATEADD(TO_DATE(send_time_day,'yyyymmdd'),-1,'dd'),1,10),'-','') as use_date from uat.ai_sale_experiment_contrast_union_end0317_all_new)  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date   AND c.is_stu IS NULL AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from id1)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from id1) 
where a.coupon_type is not null

;

--- 去掉编码 

drop table if EXISTS uat.ai_sale_user_id_0317_all_consume_feature_1_A;
create table uat.ai_sale_user_id_0317_all_consume_feature_1_A as 
with city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
)
,coupon_imf as (
    select benefit_name, 
        CASE
        when benefit_name = '8折优惠券(最高立减30元)' THEN 8
        WHEN benefit_name = '8折优惠券(最高立减35元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减40元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减30元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减35元)' THEN 8

        WHEN INSTR(benefit_name, '折') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '折') - 2, 2) AS DOUBLE) / 10
        ELSE NULL
    END AS 折扣,
    CASE 
        WHEN INSTR(benefit_name, '最高立减') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '最高立减') + 4, INSTR(benefit_name, '元') - INSTR(benefit_name, '最高立减') - 4) AS INT)
        ELSE NULL
    END AS 最高减免金额,
    IF(benefit_name='',NULL, if(benefit_name like "%菜品%",1,0)) 是否菜品券
from uat.ai_sale_experiment_contrast_union_end0317_all_new
group by benefit_name
),
mbr_imf as(
    select a.benefit_name,mbr_id,a.send_time_day,a.treatment,a.label,b.折扣,b.最高减免金额,b.是否菜品券 from uat.ai_sale_experiment_contrast_union_end0317_all_new a
    left join coupon_imf b on a.benefit_name = b.benefit_name
)
SELECT
  a.mbr_id,
  mbr_level_name,
  avg_money,
  avg_reduce_money,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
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
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  most_fre_m,
  m_ar_times,
  most_freq_q,
  q_ar_times,
  most_freq_w,
  w_ar_times,
  avg_discount,
  avg_person,
  median_person,
  min_account,
  max_account,
  median_account,
  min_reduce,
  max_reduce,
  median_reduce,
  avg_discount_2,
  avg_per_discount_2,
  avg_per_account_2,
  usually_city_times,
  is_qw,
  a.send_time_day,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id as area_city_id_init
  ,c.area_city_id as area_city_id_usually,
  d.pro_id,
  e1.折扣 as coupon_discount,
  e1.最高减免金额 as coupon_max_reduce,
  e1.是否菜品券 as is_dish_coupon
 FROM uat.ai_sale_user_id_0317_all_consume_feature a
left join city b on a.city_name = b.city_name
left join city c on a.usually_city = c.city_name
left join pro d on a.province_name = d.province_name
left JOIN mbr_imf e1 on a.mbr_id = e1.mbr_id and a.send_time_day = e1.send_time_day and a.label = e1.label and a.treatment = e1.treatment
where a.coupon_type is not null
GROUP BY 
a.mbr_id,
  mbr_level_name,
  avg_money,
  avg_reduce_money,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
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
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  most_fre_m,
  m_ar_times,
  most_freq_q,
  q_ar_times,
  most_freq_w,
  w_ar_times,
  avg_discount,
  avg_person,
  median_person,
  min_account,
  max_account,
  median_account,
  min_reduce,
  max_reduce,
  median_reduce,
  avg_discount_2,
  avg_per_discount_2,
  avg_per_account_2,
  usually_city_times,
  is_qw,
  a.send_time_day,
  coupon_type,
  a.treatment,
  a.label,
  b.area_city_id 
  ,c.area_city_id 
  ,d.pro_id,
  e1.折扣 
  ,e1.最高减免金额 ,
  e1.是否菜品券 
;


---- 统计下数量
select treatment,coupon_type,label,COUNT(1)
from  uat.ai_sale_user_id_0317_all_consume_feature_1_A  where coupon_type is not null
GROUP BY treatment,coupon_type,label;

--
select *
from  uat.ai_sale_user_id_0317_all_consume_feature_1;
--
select label,treatment,COUNT(1) 
from uat.ai_sale_experiment_contrast_union_end0317_all_new GROUP BY label,treatment; -- 刚拼接号的

---- 券特征处理
select benefit_name, 
        CASE
        when benefit_name = '8折优惠券(最高立减30元)' THEN 8
        WHEN benefit_name = '8折优惠券(最高立减35元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减40元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减30元)' THEN 8
        WHEN  benefit_name = '惊喜礼遇-8折优惠券(最高立减35元)' THEN 8

        WHEN INSTR(benefit_name, '折') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '折') - 2, 2) AS DOUBLE) / 10
        ELSE NULL
    END AS 折扣,
    CASE 
        WHEN INSTR(benefit_name, '最高立减') > 0 THEN CAST(SUBSTR(benefit_name, INSTR(benefit_name, '最高立减') + 4, INSTR(benefit_name, '元') - INSTR(benefit_name, '最高立减') - 4) AS INT)
        ELSE NULL
    END AS 最高减免金额,
    IF(benefit_name='',NULL, if(benefit_name like "%菜品%",1,0)) 是否菜品券
from uat.ai_sale_experiment_contrast_union_end0317_all_new
group by benefit_name;
----



-- create table uat.ai_sale_user_id_0316_feature_drop_duplicate as 
select * from uat.ai_sale_user_id_0316_feature;
---
select treatment,label,COUNT(1) 
from (select DISTINCT * from uat.ai_sale_user_id_0316_feature) GROUP BY treatment,label;
---
select mbr_id,send_time_day,treatment,label,COUNT(1) 
from uat.ai_sale_user_id_0316_feature GROUP BY  mbr_id,send_time_day,treatment,label;

---
select distinct * from uat.ai_sale_user_id_0316_feature 
where mbr_id='0100000051171185' and send_time_day = '20241204';

---
select  last_expense_time,send_time_day,df_last_expense_time
from uat.ai_sale_user_id_0317_all_feature;

---
select label,COUNT(1) 
from uat.ai_sale_user_id_0317_all_consume_feature_1_A 
where df_last_expense_time>=365  group by LABEL;