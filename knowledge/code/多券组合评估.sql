
---- 
CREATE table uat.ai_sale_evaluate_table11 AS 
SELECT * from uat.ai_sale_evaluate_table1;

---
SELECT * FROM uat.ai_sale_valid_group_0326;


--
SELECT benefit_name,COUNT(1),round(AVG(uplift),5)
FROM uat.ai_sale_evaluate_table1 
where group='exp' GROUP BY benefit_name; 

-- benefit_name
select * 
from uat.ai_sale_valid_group_0326 where benefit_name='';
---
with table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table1
UNION all
SELECT mbr_id,CONCAT('exp_',benefit_name) as group from  uat.ai_sale_evaluate_table1 WHERE group='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,3) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;




----
SELECT
  recent_order_forbid_date_cnt,COUNT(1)
 FROM alg_prd_dev.ads_algo_material_recommend_check_df
 WHERE ds = '2025052915' GROUP BY recent_order_forbid_date_cnt;
 ---
 drop table uat.ai_sale_evaluate_table3;
 CREATE TABLE IF NOT EXISTS uat.ai_sale_evaluate_table3(
	mbr_id STRING  COMMENT '会员唯一标识',
    init_name STRING COMMENT '会员初始名称',
    benefit_name STRING COMMENT '福利名称',
    uplift FLOAT COMMENT '提升情况',
    group STRING COMMENT '会员组别') 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true') 
LIFECYCLE 30;


---
CREATE table uat.ai_sale_evaluate_table2 AS 
SELECT * from uat.ai_sale_evaluate_table21;


---

with table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table2
UNION all
-- SELECT mbr_id,CONCAT('exp_',benefit_name) as group from  uat.ai_sale_evaluate_table1 WHERE group='exp'
-- UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


---  只看空白
with table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table2 a where EXISTS (select 1 from uat.ai_sale_valid_group_0326 b where a.mbr_id = b.mbr_id and b.benefit_name='')
UNION all
-- SELECT mbr_id,CONCAT('exp_',benefit_name) as group from  uat.ai_sale_evaluate_table1 WHERE group='exp'
-- UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;

---
SELECT * from uat.ai_sale_evaluate_table3;


---
with table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table3 a where EXISTS (select 1 from uat.ai_sale_valid_group_0326 b where a.mbr_id = b.mbr_id and b.benefit_name!='')
UNION all
SELECT mbr_id,CONCAT('exp_',benefit_name) as group from  uat.ai_sale_evaluate_table3 a WHERE group='exp' and  EXISTS (select 1 from uat.ai_sale_valid_group_0326 b where a.mbr_id = b.mbr_id and b.benefit_name!='')
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


---- 加一组单券的平均
WITH table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from  uat.ai_sale_evaluate_table2 WHERE group='exp' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from  uat.ai_sale_evaluate_table2 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table2
UNION all
SELECT mbr_id,'all_single' as group from  uat.ai_sale_evaluate_table2 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


--
SELECT * from uat.ai_sale_evaluate_table2 where group!='exp';


--
with table1 as (
SELECT group,init_name,count(1) as cnt
from  uat.ai_sale_evaluate_table21 where group='exp' GROUP BY group,init_name)
,
table2 as(
SELECT group,init_name,count(1) as cnt
from  uat.ai_sale_evaluate_table3 WHERE group='exp' GROUP BY group,init_name)
select table1.group,table1.init_name,table1.cnt as cnt1 ,table2.cnt as cnt2 from table1 left JOIN table2 on table1.init_name=table2.init_name

;

----


---- 加一组单券的平均
WITH table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from  uat.ai_sale_evaluate_table3 WHERE group='exp' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from  uat.ai_sale_evaluate_table3 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from  uat.ai_sale_evaluate_table3
UNION all
SELECT mbr_id,'all_single' as group from  uat.ai_sale_evaluate_table3 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;



----
CREATE TABLE IF NOT EXISTS uat.ai_sale_evaluate_table4(
	mbr_id string COMMENT '会员唯一标识',
    init_name STRING COMMENT '会员初始名称',
    benefit_name STRING COMMENT '福利名称',
    uplift FLOAT COMMENT '提升情况',
    group STRING COMMENT '会员组别') 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true') 
LIFECYCLE 30;
---
CREATE TABLE IF NOT EXISTS uat.ai_sale_evaluate_table5(
		mbr_id string COMMENT '会员唯一标识',
    init_name STRING COMMENT '会员初始名称',
    benefit_name STRING COMMENT '福利名称',
    uplift FLOAT COMMENT '提升情况',
    group STRING COMMENT '会员组别') 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='营销人群') 
LIFECYCLE 30;


----
select * FROM uat.ai_sale_evaluate_table4;

---- v1 模型对比 v2
with table0 as (
    select *,ROW_NUMBER() OVER (PARTITION BY group,benefit_name ORDER BY uplift DESC) AS rn from uat.ai_sale_evaluate_table4
)
,table1 as (
select mbr_id,init_name as  group from table0  WHERE rn<=10000
UNION  ALL 
(select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
limit 100000)
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


----
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='v20'
)


,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from table000 WHERE group='exp' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table000 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table000 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;

-- 单实验组
WITH  table1 as (

select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'exp' as group from uat.ai_sale_evaluate_table5 where ds='v21exp'
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


---
SELECT benefit_name,COUNT(1),avg(uplift) from uat.ai_sale_evaluate_table5 
where ds='v21exp' GROUP BY benefit_name;


---
SELECT benefit_name,COUNT(1),avg(uplift) from uat.ai_sale_evaluate_table5 
where ds='v20' and group='exp' GROUP BY benefit_name;

---
SELECT SUM(uplift),COUNT(1) from uat.ai_sale_evaluate_table5 
where ds='v21exp';


---
SELECT SUM(uplift),COUNT(1) from uat.ai_sale_evaluate_table5 
where ds='v20' and group='exp';



---
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='33exp'
),
 table001 as (
    select * from uat.ai_sale_evaluate_table5 where ds='33exp'
)

,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from table000 WHERE group='exp' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table001 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table001 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;

---
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='34exp_s'
),
 table001 as (
    select * from uat.ai_sale_evaluate_table5 where ds='34exp'
)

,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from table000 WHERE group='exp2' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table001 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table001 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;

----
with table1 as (
select benefit_name,COUNT(1)  c1
from uat.ai_sale_evaluate_table5 where ds='34exp_s' and group='exp' GROUP BY benefit_name),
table2 as (
select benefit_name,COUNT(1) c2
from uat.ai_sale_evaluate_table5 where ds='34exp' and group='exp' GROUP BY benefit_name)
select a.benefit_name,a.c1,b.c2 from table1 a LEFT JOIN table2 b on a.benefit_name=b.benefit_name;


---
select benefit_name,COUNT(1) 
from  uat.ai_sale_evaluate_table5 WHERE ds='34exp_s' and group='exp2' GROUP BY benefit_name;
--
select benefit_name,COUNT(1) 
from  uat.ai_sale_evaluate_table5 WHERE ds='34exp' and group='exp' GROUP BY benefit_name;



---- 先采样
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp'
),
 table001 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp'
)

,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from table000 WHERE group='exp' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table001 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table001 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;



----
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp_s'
),
 table001 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp'
)

,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from table000 WHERE group='exp2' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table001 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table001 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
),
 mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;

---


---
select init_name,COUNT(1) from  uat.ai_sale_evaluate_table5 WHERE ds='nsga3_0812' GROUP BY init_name;
----
---- 加一组单券的平均
WITH table000 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp_s'
),
table001 as (
    select * from uat.ai_sale_evaluate_table5 where ds='36exp'
)

,table0 as ( -- 先看实验组的情况
    select benefit_name,count(1) as select_num
        from uat.ai_sale_evaluate_table5 WHERE ds='nsga3_0812_gen100' GROUP BY benefit_name
),
table00 as (
    select a.group,a.mbr_id,a.init_name,ROW_NUMBER() OVER (PARTITION BY a.init_name ORDER BY RAND(100),UUID() DESC) AS rn,select_num
        from table001 a 
        left JOIN table0 b on a.init_name=b.benefit_name
        WHERE a.group!='exp' 
)
-- SELECT group,init_name,count(1) as select_num from table00 where rn<=select_num GROUP BY group,init_name;

, table1 as (
select mbr_id,group from table000
UNION all
SELECT mbr_id,'all_single' as group from table001 WHERE group!='exp'
UNION  ALL 
select mbr_id,'empty' as group 
from uat.ai_sale_valid_group_0326 where benefit_name=''
UNION ALL 
select mbr_id,'sample_single' as group from table00 where rn<=select_num
UNION ALL 
select mbr_id,'nsga_exp' as group from uat.ai_sale_evaluate_table5 WHERE ds='nsga3_0812' 
),
mbr_gp as (
    select group,count(1) as 总人数 from  table1 GROUP BY group
),
pos_bill as (
    select a.group,c.总人数,
           COUNT(DISTINCT b.mbr_id) as 出单人数,
           sum(if(b.mbr_id is not null,1,0)) as 出单量,
           round(sum(actual_bill_money), 2) as 总实收,
           round(sum(bill_origin_money - actual_bill_money), 2) as 总优惠,
           round(AVG(actual_bill_money), 2) as 桌均实收,
           round(avg(bill_origin_money - actual_bill_money), 2) as 桌均优惠,
           round(AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money), 2) as 桌ROI,
           null as 桌增量ROI,
           round(sum(actual_bill_money)/c.总人数, 2) as 人均实收,
           round(sum(bill_origin_money - actual_bill_money)/c.总人数, 2) AS 人均优惠,
           round((sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数), 2) AS 人ROI,
           NULL AS 人增量ROI,
           round(count(1)/c.总人数,5) AS 召回率
    FROM table1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.group = c.group
    WHERE b.ds>=20250310 and b.ds<=20250316 and b.mbr_id is not NULL  
    GROUP BY a.group,c.总人数
)
SELECT * from pos_bill;


----
SELECT
  task_type,
  task_id,
  task_name,
  cohort_cdp_id,
  cohort_cdp_name,
  cohort_cdp_counts,
  cdp_id,
  cdp_name,
  cdp_total_counts,
  is_experiment,
  sub_task_id,
  channel_type_map,
  template_id,
  is_coupon,
  template_type,
  start_time,
  end_time,
  channel_message_content_map,
  send_cnt,
  send_success_cnt,
  schedule_id,
  duizhao_cdp_map,
  p_date,
  ds
 FROM edw_prd.dws_mbr_gmp_cdp_mapping_sum_df
 WHERE ds = '20250811';