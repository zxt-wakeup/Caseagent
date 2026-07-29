----
select benefit_name,COUNT(1) from uat.ai_sale_valid_group_0326 GROUP BY benefit_name;
----
drop table if EXISTS  uat.ai_sale_random_valid;
create table uat.ai_sale_random_valid as 
select mbr_id,benefit_name from uat.ai_sale_valid_group_0326
UNION 
select mbr_id,'整体实验组' as benefit_name from uat.ai_sale_valid_group_0326 where benefit_name!=''
UNION 
select mbr_id,'对照组随机8万' as benefit_name from uat.ai_sale_valid_group_0326 where benefit_name='' and RAND()<0.044444;


---
select benefit_name,COUNT(1) from uat.ai_sale_random_valid GROUP BY benefit_name;

----
create table uat.ai_sale_random_valid_result as 
WITH  
table1 as(
--    SELECT mbr_id,substr(remark,-4) as type
select mbr_id,benefit_name as type from uat.ai_sale_random_valid 
)
,
mbr_gp as (
    select type,count(1) as 总人数 from table1 GROUP BY type
),
pos_bill as (
    select a.type,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,count(1)/c.总人数 AS 召回率
    FROM  table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;


----
