
--- 
SELECT template_name,SUBSTR(send_time,1,10),count(1)
from edw_prd.dwd_mbr_new_coupon_record_df 
where ds='${bizdate}' and remark like "%短信%" and remark LIKE '%总部发起%' and 
    send_time>DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-120,'dd') GROUP BY template_name,SUBSTR(send_time,1,10);




---
select ds,COUNT(1)
from udi.ods_cdp_segmentations_detail_di_new 
where ds>='20241201' and ds<='20241225' and id ='1008969' 
GROUP BY ds;


--- 方式一 整理cdpid 但得手动获取开货日期，圈选日期 
CREATE table uat.ai_sale_user_a as 
with table1 as (
select id,MIN(ds) as ds from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241001' and id in(1009590, 1009592, 1009594, 1009596, 1009598, 
            1009600, 1009602, 1009604, 1009606, 1009608, 1009610, 1009772, 1009773,
             1009775, 1009776, 1009778, 1009779, 1009781, 1009782, 1009834, 1009835, 
             1009942, 1009943, 1010036, 1010037, 1009800, 1009801, 1009803, 1009804, 
             1009934, 1009935, 1009684, 1009687, 1009694, 1009697) GROUP BY id),
mbr1 as (
    select a.id,a.mbr_id,a.ds as quanxuan_day from udi.ods_cdp_segmentations_detail_di_new a
            where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
)select * from mbr1;
---
with table1 as (
    select id,COUNT(1) as count1 from  uat.ai_sale_user_a GROUP BY id
),
table2 as(
SELECT a.id,a.quanxuan_day,c.count1, replace(SUBSTR(b.send_time,1,10),'-','') as s_time,COUNT(1) as times from  uat.ai_sale_user_a a
 left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20250301 and replace(SUBSTR(send_time,1,10),'-','')>=20241101 and activity_parent_type='精准投放' and remark like"%总部发起%") b 
on a.mbr_id = b.mbr_id
left JOIN table1 c
    ON a.id = c.id
 GROUP BY a.id,c.count1,replace(SUBSTR(b.send_time,1,10),'-',''),a.quanxuan_day)

 SELECT id,quanxuan_day,count1,s_time,times,ROW_NUMBER() OVER (PARTITION BY id ORDER BY times DESC) AS rn from table2;

---
SELECT replace(SUBSTR(send_time,1,10),'-',''),COUNT(1)
from edw_prd.dwd_mbr_new_coupon_record_df 
where ds=20250201 and mbr_id in (select mbr_id
            from udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241201' and ds<='20241225' and id ='1008969' 
            GROUP BY mbr_id) and replace(SUBSTR(send_time,1,10),'-','')>'20241210'
            and activity_parent_type='精准投放' GROUP BY replace(SUBSTR(send_time,1,10),'-','');


--- 
SELECT template_creator,remark,benefit_name, replace(SUBSTR(send_time,1,10),'-','') as send_time,coupon_name,coupon_type,template_product,count(1)
from edw_prd.dwd_mbr_new_coupon_record_df  
where ds=20250301 and (remark like'%总部发起-促活%' or remark like'%总部发起-沉默%')
and remark not like"%私域%" and  activity_parent_type='精准投放' 
and replace(SUBSTR(send_time,1,10),'-','')>='20241201' 
GROUP BY template_creator,remark,benefit_name, replace(SUBSTR(send_time,1,10),'-',''),coupon_name,coupon_type,template_product;

---
SELECT *
from edw_prd.dwd_mbr_new_coupon_record_df  
where ds=20250301 and (remark like'%总部发起-促活%' or remark like'%总部发起-沉默%')
and remark not like"%私域%" and  activity_parent_type='精准投放' 
and replace(SUBSTR(send_time,1,10),'-','')>='20241201' 
and benefit_name='“辣王专属”券(满100元可用)';


---- 3.1 号之前的出单
drop table if EXISTS uat.ai_sale_mbr_expriment;
create table uat.ai_sale_mbr_expriment as 
SELECT mbr_id,template_creator,remark,benefit_name, replace(SUBSTR(send_time,1,10),'-','') as send_time_day,coupon_name,coupon_type,template_product,is_hx,send_time,verifi_time
from edw_prd.dwd_mbr_new_coupon_record_df  
where ds=20250301 and (remark like'%总部发起-促活%' or remark like'%总部发起-沉默%')
and remark not like"%私域%" and  activity_parent_type='精准投放' 
and replace(SUBSTR(send_time,1,10),'-','')>='20241201';

-- ishx数量 126w
select  is_hx,COUNT(1) from uat.ai_sale_mbr_expriment GROUP BY is_hx;

--- 1 1
select  COUNT(1) from uat.ai_sale_mbr_expriment where is_hx='Y'
and verifi_time<=DATEADD(send_time,14,'dd');


--- 3990w  is_hx = N 并且14天未消费
select  COUNT(1) from uat.ai_sale_mbr_expriment a  where is_hx='N' 
and not EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>20241101 
and  a.mbr_id = c.mbr_id 
    and TO_DATE(c.ds,'yyyymmdd')>=DATEADD(TO_DATE(a.send_time_day,'yyyymmdd'),1,'dd') 
    and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.send_time_day,'yyyymmdd'),14,'dd'))
;


-- 获取对照组的圈选日期
drop table if exists uat.ai_sale_user_contrast_date;
CREATE table uat.ai_sale_user_contrast_date as 
with table1 as (
select id,min(ds) as ds,COUNT(1) as gp_num from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241001' and id in(
                1009591, 1009593, 1009595, 1009597, 1009599, 1009601, 1009603, 1009605, 1009607, 1009609, 
                1009611, 1009774, 1009777, 1009780, 1009783, 1009839, 1009944, 1010038, 1009802, 1009805, 
                1009936, 1009689, 1009688, 1009700, 1009699, 1008586, 1008588, 1008618, 1008592, 1008594, 
                1008604, 1008610, 1008620, 1008622, 1008629, 1008637, 1008975, 1009197, 1009251, 1010221, 
                1010255, 1010257, 1010229, 1010232, 1010235, 1010238, 1010241, 1010244, 1010247, 
                1010250, 1010267, 1010269, 1010271, 1010273, 1010276, 1010280, 1010286, 1009802, 1009805, 
                1009936) GROUP BY id),
mbr1 as (
    select a.id,a.mbr_id,a.ds as quanxuan_day
    from udi.ods_cdp_segmentations_detail_di_new a
            where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
)select * from mbr1;



----  无券未消费 743w
select COUNT(1) from(
SELECT  id
        ,a.mbr_id
        ,quanxuan_day
        ,c.open_time
FROM    uat.ai_sale_user_contrast_date a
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
                -- AND     activity_parent_type = '精准投放'
            ) b
ON      a.mbr_id = b.mbr_id
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),-6,'dd') <= b.send_time
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),6,'dd') >= b.send_time
left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
on a.mbr_id = c.mbr_id 
    and TO_DATE(c.ds,'yyyymmdd')>=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),1,'dd') 
    and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd')
where
     b.mbr_id is null  -- 限制无券
     and c.open_time is null -- 限制未消费
)
;

--- 无券消费 114423
select COUNT(1) from(
SELECT  id
        ,a.mbr_id
        ,quanxuan_day
        ,max(c.open_time) as end_time
        ,COUNT(c.open_time) as times
FROM    uat.ai_sale_user_contrast_date a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301
                AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                AND     (
                            remark LIKE '%总部发起-促活%'
                            OR      remark LIKE '%总部发起-沉默%'
                )
                AND     remark NOT LIKE "%私域%"
                AND     activity_parent_type = '精准投放'
                -- and remark LIKE '%总部发起%'
            ) b
ON      a.mbr_id = b.mbr_id
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),-6,'dd') <= b.send_time
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd') >= b.send_time
left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
on a.mbr_id = c.mbr_id 
    and TO_DATE(c.ds,'yyyymmdd')>=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),1,'dd') 
    and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd')
where
     b.mbr_id is null  -- 限制无券
     and c.open_time is not null -- 限制消费
GROUP BY id,a.mbr_id,quanxuan_day
)
;
--
----  时间
select COUNT(1) from(
SELECT  id
        ,a.mbr_id
        ,quanxuan_day
        ,rn
        ,b.send_time,b.remark,b.is_available,b.activity_create_time,b.effective_end_time
FROM    uat.ai_sale_user_contrast_date a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301
                AND     REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101') b
ON      a.mbr_id = b.mbr_id
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),-6,'dd') <= b.send_time
AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),6,'dd') >= b.send_time
where b.mbr_id is null
)
;
--- 最终的人群表
DROP TABLE uat.ai_sale_user_id_0312;
CREATE table uat.ai_sale_user_id_0312 as
    select mbr_id,send_time_day,coupon_type,benefit_name,1 as treatment,1 as label from --- 发券 出单
    uat.ai_sale_mbr_expriment where is_hx='Y' 
    and verifi_time<=DATEADD(send_time,14,'dd') 
    union
    select mbr_id,send_time_day,coupon_type,benefit_name,1 as treatment,0 as label from 
    uat.ai_sale_mbr_expriment a where is_hx='N' 
        and not EXISTS (select 1 from edw_prd.dws_mbr_pos_bill_di c where c.ds>20241101  --发券未出单 
        and  a.mbr_id = c.mbr_id 
            and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.send_time_day,'yyyymmdd') -- t
            and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.send_time_day,'yyyymmdd'),13,'dd')) -- t14
    union 
    select mbr_id,replace(SUBSTR(DATEADD(TO_DATE(quanxuan_day,'yyyymmdd'),1,'dd'),1,10),'-','') as send_time_day,'','',0 as treatment,1 as label 
            from (
                    SELECT  id
                    ,a.mbr_id
                    ,quanxuan_day
                    ,max(c.open_time) as end_time
                    ,COUNT(c.open_time) as times
            FROM    uat.ai_sale_user_contrast_date a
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
            AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),-6,'dd') <= b.send_time
            AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd') >= b.send_time
            left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
            on a.mbr_id = c.mbr_id 
                and TO_DATE(c.ds,'yyyymmdd')>=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),1,'dd') 
                and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd')
            where
                b.mbr_id is null  -- 限制无券
                and c.open_time is not null -- 限制消费
            GROUP BY id,a.mbr_id,quanxuan_day
                )
    UNION 
    SELECT  a.mbr_id,replace(SUBSTR(DATEADD(TO_DATE(quanxuan_day,'yyyymmdd'),1,'dd'),1,10),'-','') as send_time_day,'','',0 as treatment,0 as label 
            FROM    uat.ai_sale_user_contrast_date a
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
                            -- AND     activity_parent_type = '精准投放'
                        ) b
            ON      a.mbr_id = b.mbr_id
            AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),-6,'dd') <= b.send_time
            AND     DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd') >= b.send_time
            left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20241101) c
            on a.mbr_id = c.mbr_id 
                and TO_DATE(c.ds,'yyyymmdd')>=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),1,'dd') 
                and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.quanxuan_day,'yyyymmdd'),14,'dd')
            where
                b.mbr_id is null  -- 限制无券
                and c.open_time is null -- 限制未消费
            ;


---
SELECT  activity_parent_type,coupon_name,remark,benefit_name
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101' GROUP BY activity_parent_type,coupon_name,remark,benefit_name;


----
select COUNT(DISTINCT mbr_id) from uat.ai_sale_user_id_0312;
---
select benefit_name,coupon_type,coupon_name
from uat.ai_sale_mbr_expriment GROUP BY benefit_name,coupon_type,coupon_name;

---
SELECT benefit_name,template_type,template_remark,coupon_name,coupon_price,coupon_type,channel
FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301 and REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                GROUP BY benefit_name,template_type,template_remark,coupon_name,coupon_price,coupon_type,channel;
---
SELECT coupon_type,coupon_name
FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301 and REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101'
                GROUP BY  coupon_type,coupon_name;

---
select id,ds,COUNT(1) from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241231' and id in(
                1009773
) GROUP BY id,ds;    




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
                WHERE   ds = 20250314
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
                WHERE   ds = 20250314
            ) b
ON      a.id = b.id
left JOIN table1 on b.对照组人群包id = table1.对照组人群包id
 where a.rn=1),
con_start as ( -- 获取人群包得首次出现ds
select id,MIN(ds) as ds from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241001' and id in(SELECT  对照组人群包id
                FROM    alg_prd.ai_sale_train_sample_id_test
                WHERE   ds = 20250314 GROUP BY 对照组人群包id) GROUP BY id),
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
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),-6,'dd') <= b.send_time -- 应该得 + 7
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),7,'dd') >= b.send_time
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
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),-6,'dd') <= b.send_time
    AND     DATEADD(TO_DATE(a.min_s_time,'yyyymmdd'),6,'dd') >= b.send_time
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
select COUNT(1) FROM  uat.ai_sale_contrast_0314;




----- 实验组
-- CREATE table  uat.ai_sale_experiment_0314 as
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
select count(1) from taable4_02;
select * from taable4_01
union
select * from taable4_02;

--- 
SELECT COUNT(1) from  uat.ai_sale_experiment_0314;