


--- 对照组
with table1 as (
    SELECT  min(a.s_time) as s_time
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
table2 as (
SELECT  a.id
        ,a.s_time
        ,b.对照组人群包id
        ,b.month
        ,b.发券日期
        ,table1.s_time as min_s_time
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

 table3 as( -- 取出对照组的人群
     select a.对照组人群包id as id,a.min_s_time,b.mbr_id from (select 对照组人群包id,min_s_time from table2 GROUP BY 对照组人群包id,min_s_time) a 
     LEFT JOIN udi.ods_cdp_segmentations_detail_di_new b
ON      a.对照组人群包id = b.id
AND     a.min_s_time = b.ds
AND     b.ds > 20241201 GROUP BY a.对照组人群包id,a.min_s_time,b.mbr_id
 )
 select id,count(mbr_id) from table3 GROUP BY id;

---
with table1 as (
select id,ds,COUNT(1) from  udi.ods_cdp_segmentations_detail_di_new 
            where ds>='20241201' and id in(1009591, 1009593, 1009595, 1009597, 1009599, 1009601, 1009603, 1009605, 1009607, 1009609, 
                1009611, 1009774, 1009777, 1009780, 1009783, 1009839, 1009944, 1010038, 1009802, 1009805, 
                1009936, 1009689, 1009688, 1009700, 1009699, 1008586, 1008588, 1008618, 1008592, 1008594, 
                1008604, 1008610, 1008620, 1008622, 1008629, 1008637, 1008975, 1009197, 1009251, 1010221, 
                1010255, 1010257, 1010229, 1010232, 1010235, 1010238, 1010241, 1010244, 1010247, 
                1010250, 1010267, 1010269, 1010271, 1010273, 1010276, 1010280, 1010286, 1009802, 1009805, 
                1009936) GROUP BY id,ds)
select *,ROW_NUMBER() OVER (PARTITION BY id ORDER BY ds) AS rn from table1;

-- mbr1 as (
--     select a.id,a.mbr_id,a.ds as quanxuan_day from udi.ods_cdp_segmentations_detail_di_new a
--             where a.ds>='20241001' and EXISTS (SELECT 1 from table1 b where a.id = b.id and a.ds = b.ds)
-- )select * from mbr1;

select area_city_name,count(1) from(
SELECT
  city_name,area_city_name,area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' GROUP BY   city_name,area_city_name,area_city_id) GROUP BY area_city_name;