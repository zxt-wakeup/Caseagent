--- 提供的发券日期不准
--- 人群包的圈选后，不一定隔天发券，可能等好几天。人群包的圈选时间跟发券没有关系，所以只能看实际的发券情况，推断该人群包那天发券的
-- 默认人群包人群不会更新，对照组的的sendtime理论上与实验组的发券实际一致，但一个对照组可能对应多个实验组，并且实验组发券时间有差异。
--- 对照组存在部分人群 也会被触达
--- 上述问题让样本选择变得困难了
--- 获取发券日
-- 获取人群包圈选日期及数量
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

---- 获取人群包实际的发券日期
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

--- 对照组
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
select * from taable4_00
    ;

---
select * FROM  uat.ai_sale_contrast_0314;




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
            -- where 
        GROUP BY a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,b.send_time,
    b.coupon_type,b.benefit_name
)
,
table4 as ( -- 7天的限制条件
    select a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,b.send_time,
    b.coupon_type,b.benefit_name,
     if(b.is_hx = 'Y' and DATEADD(b.send_time,7,'dd') >= b.verifi_time ,1,0) as theory_hx_status -- 7天内消费才算正样本
            from table3 a 
            left join (SELECT  remark,mbr_id,verifi_time,is_hx,effective_start_time,effective_end_time,send_time
                    ,coupon_type,benefit_name
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df
                    WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                    AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101') b
                on a.mbr_id = b.mbr_id and a.s_time = REPLACE(SUBSTR(b.send_time,1,10),'-','')
                and a.remark = b.remark

)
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
        and a.theory_hx_status = 1 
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

--- 
SELECT treatment,label,COUNT(1) from  uat.ai_sale_experiment_0314 GROUP BY treatment,label;
SELECT treatment,label,COUNT(1) from  uat.ai_sale_contrast_0314 GROUP BY treatment,label;
---
DROP table if exists uat.ai_sale_experiment_contrast_union_end0316;
create table uat.ai_sale_experiment_contrast_union_end0316 AS
select * from uat.ai_sale_experiment_0314
where label=1
UNION 
select * from uat.ai_sale_experiment_0314
where label=0 and RAND()>0.7
UNION 
select * from uat.ai_sale_contrast_0314
where label=1
UNION 
select * from uat.ai_sale_contrast_0314
where label=0 and RAND()>0.7;

---
SELECT treatment,label,COUNT(1) from uat.ai_sale_experiment_contrast_union_end0316
 GROUP BY treatment,label;
---
---
select COUNT(1) from(
SELECT id,mbr_id,send_time_day,treatment,label from uat.ai_sale_experiment_contrast_union_end0316
);

----
DROP table if exists uat.ai_sale_experiment_contrast_union_end0317;
create table uat.ai_sale_experiment_contrast_union_end0317 AS
select * from uat.ai_sale_experiment_0314
where label=1
UNION 
select * from uat.ai_sale_experiment_0314
where label=0 and RAND()>0.7
UNION 
select * from uat.ai_sale_contrast_0314
where label=1
UNION 
select * from uat.ai_sale_contrast_0314
where label=0 and RAND()>0.7;


---
SELECT coupon_type,benefit_name,COUNT(1)
from  uat.ai_sale_experiment_0314 GROUP BY benefit_name,coupon_type;
SELECT coupon_type,benefit_name,COUNT(1)
from  uat.ai_sale_contrast_0314 GROUP BY benefit_name,coupon_type;
---


---
SELECT  if(_c11 is not null,1,0),COUNT(1),is_hx  from uat.ai_sale_experiment_0314_test GROUP BY if(_c11 is not null,1,0),is_hx;

---
SELECT treatment,label,COUNT(1)
from  uat.ai_sale_experiment_contrast_union_end0317 GROUP BY treatment,label;

---
SELECT treatment,label,COUNT(1)
from  uat.ai_sale_experiment_0314 GROUP BY treatment,label;

---
SELECT treatment,label,COUNT(1)
from  uat.ai_sale_contrast_0314 GROUP BY treatment,label;