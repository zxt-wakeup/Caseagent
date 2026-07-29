
--- 方式一 整理cdpid 但得手动获取开货日期，圈选日期 
drop table if exists uat.ai_sale_user_a_314;
CREATE table uat.ai_sale_user_a_314 as 
with table1 as (
select id,MIN(ds) as ds,COUNT(1) as gp_num from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241201' and id in
                (select id from alg_prd.ai_sale_train_sample_id_test where ds=20250314) 
            GROUP BY id),
mbr1 as (
    select a.id,a.mbr_id,a.ds as quanxuan_day from udi.ods_cdp_segmentations_detail_di_new a
            where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
)
select a.id,a.备注,a.对照组人群包id,a.month,a.发券日期,table1.ds,table1.gp_num as gp_num from alg_prd.ai_sale_train_sample_id_test a
left join table1 on a.id = table1.id
where a.ds=20250314;

---
drop table if exists uat.ai_sale_user_a_314a;
CREATE table uat.ai_sale_user_a_314a as 
with table1 as (
select id,MIN(ds) as ds,COUNT(1) as gp_num from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241201' and id in
                (select id from alg_prd.ai_sale_train_sample_id_test where ds=20250314) 
            GROUP BY id),
mbr1 as (
    select a.id,a.mbr_id,a.ds as quanxuan_day from udi.ods_cdp_segmentations_detail_di_new a
            where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
)
select a.id,a.gp_num,b.mbr_id,b.quanxuan_day from table1 a 
left JOIN mbr1 b on a.id = b.id;
---


select * from uat.ai_sale_user_a_314;

--- 获取发券日
CREATE table uat.ai_sale_user_a_314b as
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
select * from  uat.ai_sale_user_a_314b where rn=1;
---
SELECT  a.id
        ,a.quanxuan_day
        ,a.count1
        ,a.s_time
        ,a.times
        ,a.remark
        ,a.rn
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
        ,count(c.mbr_id) as 实验组数量
        ,count(d.mbr_id) as 实验组数量
FROM    uat.ai_sale_user_a_314b a
LEFT JOIN   (
                SELECT  id
                        ,对照组人群包id
                        ,month
                        ,发券日期
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250314
            ) b
ON      a.id = b.id
LEFT JOIN udi.ods_cdp_segmentations_detail_di_new c
ON      a.id = c.id
AND     a.s_time = c.ds
AND     c.ds > 20241201
LEFT JOIN udi.ods_cdp_segmentations_detail_di_new d
ON      b.对照组人群包id = d.id
AND     a.s_time = d.ds
AND     d.ds > 20241201
WHERE   rn = 1 
GROUP BY a.id
        ,a.quanxuan_day
        ,a.count1
        ,a.s_time
        ,a.times
        ,a.remark
        ,a.rn
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
;


 ---
select remark,activity_time from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20250301 and replace(SUBSTR(send_time,1,10),'-','')>=20241101 
and remark like "%总部发起-沉默会员-1月%" GROUP BY remark,activity_time;


---
WITH table1 as (
    select remark, replace(SUBSTR(send_time,1,10),'-','') as send_time,COUNT(1) as count1
    FROM edw_prd.dwd_mbr_new_coupon_record_df 
    where ds=20250301 and replace(SUBSTR(send_time,1,10),'-','')>=20241101 
    GROUP BY remark,replace(SUBSTR(send_time,1,10),'-','') 
)
select DISTINCT  a.*,b.remark,replace(SUBSTR(b.send_time,1,10),'-','') as send_time,b.count1
from (select *,1 as tag from alg_prd.ai_sale_train_sample_id_test where ds=20250314) a 
left JOIN (select *,1 as tag from table1) b
ON  b.remark like CONCAT('%', a.备注, '%') and a.tag = b.tag
where ds=20250314;

---
-- select *
--     FROM edw_prd.dwd_mbr_new_coupon_record_df 
--     where ds=20250301 and remark LIKE  '%增长中心-会员部-公共->总部发起->总部发起-沉默会员-12月红海唤醒P3A-1%';

-- ---
-- ---
-- select *
--     FROM edw_prd.dwd_mbr_new_coupon_record_df 
--     where ds=20250301 and remark LIKE  '%市场部-会员运营-2025年短信费用专用-总部发起-沉默会员-12月红海唤醒P3A-4%';

--
---
select id,ds,COUNT(1) from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20250122' and ds<='20250125' and id in(
                1009772,
                1009773,
                1009775,
                1009776,
                1009778,
                1009779,
                1009781,
                1009782
                ) 
                GROUP BY id,ds;  

---- 获取对照组的 发送日期
SELECT  a.id
        ,a.s_time
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
FROM    uat.ai_sale_user_a_314b a
LEFT JOIN   (
                SELECT  id
                        ,对照组人群包id
                        ,month
                        ,发券日期
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250314
            ) b
ON      a.id = b.id;

---
select * from uat.ai_sale_user_a_314b;

----
SELECT * from uat.ai_sale_user_a_314;

---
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
                WHERE   ds = 20250314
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
    select a.id,a.s_time,a.remark,a.mbr_id,b.is_hx,b.verifi_time,effective_start_time,effective_end_time,
    b.coupon_type,b.benefit_name,
     if(b.is_hx = 'Y' and DATEADD(b.send_time,7,'dd') >= b.verifi_time ,1,0) as theory_hx_status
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
    -- left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
    -- on a.mbr_id = c.mbr_id 
    --     and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.s_time,'yyyymmdd') -- 发券日开始
    --     and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.s_time,'yyyymmdd'),6,'dd') -- t+6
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
        and c.open_time is   null -- 限制未消费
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
