--odps sql 
--********************************************************************--
--创建时间:2025-12-15 14:28:41
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select case when a.crm_company_id ='1000019434' then '十八汆'
          when a.crm_company_id ='1000025366' then '苗师兄'
          when a.crm_company_id in('1000063290','1000067379')  then '漢舍'
          when a.crm_company_id in('1000028125','1000028128') then '小嗨火锅'
          when a.crm_company_id in('1000018885') then '焰请烤肉'
          when a.crm_company_id ='1000069343' then '宴来湘'
          else 品牌名 end as 品牌名,crm_company_id
from 
(select crm_company_id,max(brand_name)as 品牌名
from udi.ods_api_tcsl_shop_list_df
where ds = max_pt('udi.ods_api_tcsl_shop_list_df')
and brand_name!='默认品牌'
group by crm_company_id)as a;


--
SELECT  *
FROM    cmdm.dim_new_biz_mbr_basic_df
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
AND     TO_CHAR(create_time,'yyyymmdd') BETWEEN '${reg_begin}' AND '${reg_end}'
AND     shop_name LIKE "%焰请烤肉%"
;



--
SELECT
  brand_name
  ,MIN(ds)
 FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >0 GROUP BY brand_name;


 --- 平均价格
  set odps.sql.hive.compatible=true;
 with table1 as (
     select case when a.crm_company_id ='1000019434' then '十八汆'
          when a.crm_company_id ='1000025366' then '苗师兄'
          when a.crm_company_id in('1000063290','1000067379')  then '漢舍'
          when a.crm_company_id in('1000028125','1000028128') then '小嗨火锅'
          when a.crm_company_id in('1000018885') then '焰请烤肉'
          when a.crm_company_id ='1000069343' then '宴来湘'
          else 品牌名 end as 品牌名,crm_company_id
from 
(select crm_company_id,max(brand_name)as 品牌名
from udi.ods_api_tcsl_shop_list_df
where ds = max_pt('udi.ods_api_tcsl_shop_list_df')
and brand_name!='默认品牌'
group by crm_company_id)as a
 ),
 table2 as (
 SELECT  b.品牌名 as brand_name, avg(datediff(from_unixtime(unix_timestamp(ds, 'yyyyMMdd')),create_time)) as diff_time
FROM    cmdm.dim_new_biz_mbr_basic_df a left join table1 b
on a.company_id=b.crm_company_id
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
GROUP BY b.品牌名),
table3 as(
 SELECT
  brand_name,COUNT(1) as 完单量,AVG(last_total) as 平均单价,AVG(last_total/orig_total) as 平均折扣,avg(orig_total-last_total) as 平均优惠
 FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >= 0
 GROUP BY brand_name),
 diff_time0 as (
 SELECT
  brand_name,member_id,MAX(ds) as last_consume_time
 FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >0
 GROUP BY brand_name,member_id),
diff_time as (
    select brand_name,member_id,last_consume_time,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(last_consume_time,'yyyymmdd'),'dd') as diff_time from diff_time0 
),
diff_time2 as(
select brand_name,round(AVG(diff_time),2) as 距离上次消费 from diff_time GROUP BY brand_name)
 select b.brand_name,b.完单量,round(b.平均单价,2) as 平均单价,
        round(b.平均折扣,2) as 平均折扣,
        round(b.平均优惠,2) as 平均优惠,
        round(diff_time,2) as 平均注册时长,
        c.距离上次消费
    from table2 a 
 left join table3 b
 on a.brand_name=b.brand_name
 left join diff_time2 c
 on a.brand_name=c.brand_name
 where a.brand_name is not NULL 
 ;
--
 SELECT
  brand_name
 FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds > '20241215'
 GROUP BY brand_name;
--
 set odps.sql.hive.compatible=true;
 SELECT  company_name
FROM    cmdm.dim_new_biz_mbr_basic_df
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
GROUP BY company_name
;
 --- 会员时长
 set odps.sql.hive.compatible=true;
 with table1 as (
     select case when a.crm_company_id ='1000019434' then '十八汆'
          when a.crm_company_id ='1000025366' then '苗师兄'
          when a.crm_company_id in('1000063290','1000067379')  then '漢舍'
          when a.crm_company_id in('1000028125','1000028128') then '小嗨火锅'
          when a.crm_company_id in('1000018885') then '焰请烤肉'
          when a.crm_company_id ='1000069343' then '宴来湘'
          else 品牌名 end as 品牌名,crm_company_id
from 
(select crm_company_id,max(brand_name)as 品牌名
from udi.ods_api_tcsl_shop_list_df
where ds = max_pt('udi.ods_api_tcsl_shop_list_df')
and brand_name!='默认品牌'
group by crm_company_id)as a
 )
 SELECT  b.品牌名, avg(datediff(from_unixtime(unix_timestamp(ds, 'yyyyMMdd')),create_time)) as diff_time
FROM    cmdm.dim_new_biz_mbr_basic_df a left join table1 b
on a.company_id=b.crm_company_id
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
GROUP BY b.品牌名
;


--- 距离上次消费
with diff_time0 as (
 SELECT
  brand_name,member_id,MAX(ds) as last_consume_time
 FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >0
 GROUP BY brand_name,member_id),
diff_time as (
    select brand_name,member_id,last_consume_time,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(last_consume_time,'yyyymmdd'),'dd') as diff_time from diff_time0 
)
select * from diff_time
;
--- 


--- 一单会员单独看
  set odps.sql.hive.compatible=true;
 with table1 as (
     select case when a.crm_company_id ='1000019434' then '十八汆'
          when a.crm_company_id ='1000025366' then '苗师兄'
          when a.crm_company_id in('1000063290','1000067379')  then '漢舍'
          when a.crm_company_id in('1000028125','1000028128') then '小嗨火锅'
          when a.crm_company_id in('1000018885') then '焰请烤肉'
          when a.crm_company_id ='1000069343' then '宴来湘'
          else 品牌名 end as 品牌名,crm_company_id
from 
(select crm_company_id,max(brand_name)as 品牌名
from udi.ods_api_tcsl_shop_list_df
where ds = max_pt('udi.ods_api_tcsl_shop_list_df')
and brand_name!='默认品牌'
group by crm_company_id)as a
 ),
 table2 as (
 SELECT  b.品牌名 as brand_name, avg(datediff(from_unixtime(unix_timestamp(ds, 'yyyyMMdd')),create_time)) as diff_time
FROM    cmdm.dim_new_biz_mbr_basic_df a left join table1 b
on a.company_id=b.crm_company_id
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
GROUP BY b.品牌名),
one_order as (
    select member_id,count(1) as cnt1
     FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >= 0 and member_id is not null and member_id!='' and member_id!='None'   GROUP BY member_id 
),
one_order1 as (
    select brand_name,member_id,count(1) as cnt1
     FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >= 0  and  member_id is not null and member_id!='' and member_id!='None'  GROUP BY brand_name,member_id 
),
one_order11 as(
    select  brand_name,sum(if(cnt1=1,1,0)) as one_c,sum(if(cnt1=1,1,0))/COUNT(1) as one_c_rate,sum(if(cnt1=2,1,0))/COUNT(1) as two_c_rate,
    sum(if(cnt1>=3,1,0))/COUNT(1) as threeb_c_rate from one_order1 
    GROUP BY brand_name
),
bill_periods as (
    select brand_name,member_id,datediff(from_unixtime(unix_timestamp(max(ds), 'yyyyMMdd')),from_unixtime(unix_timestamp(min(ds), 'yyyyMMdd'))) as consume_span,COUNT(1) as consume_time,
    datediff(from_unixtime(unix_timestamp(max(ds), 'yyyyMMdd')),from_unixtime(unix_timestamp(min(ds), 'yyyyMMdd')))/COUNT(1) as consume_periods
     FROM edw_prd.dwd_trd_second_brand_bill_di a
 WHERE ds >= 0 and member_id is not null and member_id!='' and member_id!='None' and EXISTS (select 1 from one_order b where a.member_id = b.member_id)   GROUP BY brand_name,member_id
),
bill_periods2 as (
    select brand_name,avg(consume_span) as consume_span,avg(consume_periods) as consume_periods,AVG(consume_time) as consume_time from bill_periods GROUP BY brand_name
)
,
table3 as(
 SELECT
  brand_name,COUNT(1) as 完单量,AVG(last_total) as 平均单价,AVG(last_total/orig_total) as 平均折扣,avg(orig_total-last_total) as 平均优惠
 FROM edw_prd.dwd_trd_second_brand_bill_di a
 WHERE ds >= 0 and EXISTS (select 1 from one_order b where a.member_id = b.member_id) and member_id is not null and member_id!='' and member_id!='None'  
 GROUP BY brand_name),
 diff_time0 as (
 SELECT
  brand_name,member_id,MAX(ds) as last_consume_time
 FROM edw_prd.dwd_trd_second_brand_bill_di a
 WHERE ds >0 and EXISTS (select 1 from one_order b where a.member_id = b.member_id) and member_id is not null and member_id!='' and member_id!='None'  
 GROUP BY brand_name,member_id),
diff_time as (
    select brand_name,member_id,last_consume_time,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(last_consume_time,'yyyymmdd'),'dd') as diff_time from diff_time0 
),
diff_time2 as(
select brand_name,round(AVG(diff_time),2) as 距离上次消费 from diff_time GROUP BY brand_name)
 select b.brand_name,b.完单量,round(b.平均单价,2) as 平均单价,
        round(b.平均折扣,2) as 平均折扣,
        round(b.平均优惠,2) as 平均优惠,
        round(diff_time,2) as 平均注册时长,
        c.距离上次消费,
        d.one_c,
        round(d.one_c_rate,3) as 一单比例,
        round(d.two_c_rate,3) as 二单比例,
        round(d.threeb_c_rate,3) as 三单以上比例,
        round(e.consume_span,2) as 消费周期,
        round(e.consume_periods,2) as 平均出单周期,
        round(e.consume_time,2) as 平均消费次数
    from table2 a 
 left join table3 b
 on a.brand_name=b.brand_name
 left join diff_time2 c
 on a.brand_name=c.brand_name
 left join one_order11 d
 on a.brand_name=d.brand_name
 left join bill_periods2 e
 on a.brand_name=e.brand_name
 where a.brand_name is not NULL 
 ;

 ---
 select brand_name,member_id,count(1) as cnt1
     FROM edw_prd.dwd_trd_second_brand_bill_di
 WHERE ds >= 0 and member_id is not null and member_id!='' and member_id!='None'  GROUP BY brand_name,member_id ORDER BY count(1) DESC;

--

SELECT replace(substr(DATE_ADD(TO_DATE('202503','yyyymm'), -25),1,7),'-','');
---




-- 首单用户后续留存分析
WITH first_purchase_cohort AS (
    -- 找出每个月的首单用户
    SELECT 
        brand_name,
        member_id,
        SUBSTR(min(ds),1,6) AS cohort_month
    FROM edw_prd.dwd_trd_second_brand_bill_di
    WHERE ds >= 0  and member_id is not null and member_id!='' and member_id!='None'
        AND brand_name IS NOT NULL
        AND member_id IS NOT NULL
    GROUP BY brand_name, member_id
),
monthly_activity AS (
    -- 用户每月的活跃情况
    SELECT 
        brand_name,
        member_id,
        SUBSTR(ds,1,6) AS activity_month
    FROM edw_prd.dwd_trd_second_brand_bill_di
    WHERE ds >= 0
        AND brand_name IS NOT NULL
        AND member_id IS NOT NULL  and member_id is not null and member_id!='' and member_id!='None'
    GROUP BY brand_name, member_id, SUBSTR(ds,1,6)
),
month_sequence AS (
    SELECT 
        f.brand_name,
        f.member_id,
        f.cohort_month,
        a.activity_month,
        -- 计算月份差（activity_month - cohort_month）
        CAST(
            (CAST(SUBSTR(a.activity_month,1,4) AS INT) - CAST(SUBSTR(f.cohort_month,1,4) AS INT)) * 12
            + (CAST(SUBSTR(a.activity_month,5,2) AS INT) - CAST(SUBSTR(f.cohort_month,5,2) AS INT))
        AS INT) AS month_diff
    FROM first_purchase_cohort f
    LEFT JOIN monthly_activity a 
        ON f.brand_name = a.brand_name 
        AND f.member_id = a.member_id
        AND a.activity_month >= f.cohort_month
)
SELECT 
    brand_name,
    CONCAT(SUBSTR(cohort_month,1,4),'年',SUBSTR(cohort_month,5,2),'月') as m1,
    cohort_month,
    COUNT(DISTINCT member_id) AS cohort_size,
    -- 首单当月留存（总是100%）
    COUNT(DISTINCT member_id) AS month_0_retention,
    
    -- 次月留存（month_diff = 1）
    COUNT(DISTINCT CASE 
        WHEN month_diff = 1 THEN member_id 
    END) AS month_1_retention,
    ROUND(
        COUNT(DISTINCT CASE WHEN month_diff = 1 THEN member_id END) * 100.0 
        / COUNT(DISTINCT member_id), 
        2
    ) AS month_1_retention_rate,
    
    -- 第2个月留存（month_diff = 2）
    COUNT(DISTINCT CASE 
        WHEN month_diff = 2 THEN member_id 
    END) AS month_2_retention,
    ROUND(
        COUNT(DISTINCT CASE WHEN month_diff = 2 THEN member_id END) * 100.0 
        / COUNT(DISTINCT member_id), 
        2
    ) AS month_2_retention_rate,
    
    -- 可以继续添加更多月份...
    -- 第3个月留存（month_diff = 3）
    COUNT(DISTINCT CASE 
        WHEN month_diff = 3 THEN member_id 
    END) AS month_3_retention,
    ROUND(
        COUNT(DISTINCT CASE WHEN month_diff = 3 THEN member_id END) * 100.0 
        / COUNT(DISTINCT member_id), 
        2
    ) AS month_3_retention_rate
    
FROM month_sequence
GROUP BY brand_name, cohort_month
HAVING COUNT(DISTINCT member_id) >= 10
ORDER BY brand_name, cohort_month;
--- 注册会员数及消费会员数
  set odps.sql.hive.compatible=true;
 with table1 as (
     select case when a.crm_company_id ='1000019434' then '十八汆'
          when a.crm_company_id ='1000025366' then '苗师兄'
          when a.crm_company_id in('1000063290','1000067379')  then '漢舍'
          when a.crm_company_id in('1000028125','1000028128') then '小嗨火锅'
          when a.crm_company_id in('1000018885') then '焰请烤肉'
          when a.crm_company_id ='1000069343' then '宴来湘'
          else 品牌名 end as 品牌名,crm_company_id
from 
(select crm_company_id,max(brand_name)as 品牌名
from udi.ods_api_tcsl_shop_list_df
where ds = max_pt('udi.ods_api_tcsl_shop_list_df')
and brand_name!='默认品牌'
group by crm_company_id)as a
 ),
 table2 as (
 SELECT  b.品牌名 as brand_name, count(DISTINCT a.member_id) as reg_cnt
FROM    cmdm.dim_new_biz_mbr_basic_df a left join table1 b
on a.company_id=b.crm_company_id
WHERE   ds = MAX_PT('cmdm.dim_new_biz_mbr_basic_df')
GROUP BY b.品牌名),
table3 as (
        SELECT 
        case when brand_name like"%漢舍%" then "漢舍"
        when brand_name like"%苗师兄%" then "苗师兄"
        else brand_name end as brand_name,
        count(DISTINCT member_id) as consume_cnt
    FROM edw_prd.dwd_trd_second_brand_bill_di
    WHERE ds >= 0  and member_id is not null and member_id!='' and member_id!='None'
        AND brand_name IS NOT NULL
        AND member_id IS NOT NULL
    GROUP BY case when brand_name like"%漢舍%" then "漢舍"
        when brand_name like"%苗师兄%" then "苗师兄"
        else brand_name END 
)
SELECT a.brand_name,
       a.reg_cnt,
       b.consume_cnt,
       round(b.consume_cnt/a.reg_cnt,3) as reg_activate_rate
  FROM table2 a
  LEFT JOIN table3 b
    ON a.brand_name = b.brand_name
;

--- 
 WITH diff_time0 AS 
(
    SELECT  brand_name
            ,member_id
            ,MAX(ds) AS last_consume_time
    FROM    edw_prd.dwd_trd_second_brand_bill_di a
    WHERE   ds > 0 
    AND     member_id IS NOT NULL
    AND     member_id != ''
    AND     member_id != 'None'
    GROUP BY brand_name
             ,member_id
)
,diff_time AS 
(
    SELECT  brand_name
            ,member_id
            ,last_consume_time
            ,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(last_consume_time,'yyyymmdd'),'dd') AS diff_time
    FROM    diff_time0
)
,c1 AS 
(
    SELECT  brand_name
            ,member_id
            ,COUNT(1) AS consume_time
    FROM    edw_prd.dwd_trd_second_brand_bill_di a
    WHERE   ds > 0
    AND     member_id IS NOT NULL
    AND     member_id != ''
    AND     member_id != 'None'
    GROUP BY brand_name
             ,member_id
)
,table1 AS 
(
    SELECT  a.brand_name
            ,a.member_id
            ,case when a.consume_time>3 then '3+'
            else a.consume_time
             END AS consume_time
            ,b.diff_time
    FROM    c1 a
    JOIN    diff_time b
    ON      a.brand_name = b.brand_name
    AND     a.member_id = b.member_id
)
SELECT  a.brand_name
        ,a.consume_time
        ,SUM(IF(diff_time < 30,1,0)) AS 0_30_num
        ,SUM(IF(diff_time >= 30 AND diff_time < 90,1,0)) AS 30_90_num
        ,SUM(IF(diff_time >= 90 AND diff_time < 180,1,0)) AS 90_180_num
        ,SUM(IF(diff_time >= 180 AND diff_time < 365,1,0)) AS 180_365_num
        ,SUM(IF(diff_time >= 365,1,0)) AS 365_num
        ,ROUND(SUM(IF(diff_time < 30,1,0))/COUNT(1), 2) as 0_30_num_rate
        ,ROUND(SUM(IF(diff_time >= 30 AND diff_time < 90,1,0))/COUNT(1), 2) as 30_90_num_rate
        ,ROUND(SUM(IF(diff_time >= 90 AND diff_time < 180,1,0))/COUNT(1), 2) as 90_180_num_rate
        ,ROUND(SUM(IF(diff_time >= 180 AND diff_time < 365,1,0))/COUNT(1), 2) as 180_365_num_rate
        ,ROUND(SUM(IF(diff_time >= 365,1,0))/COUNT(1), 2) as 365_num_rate
        ,COUNT(1) as total_num
FROM    table1 a
GROUP BY a.brand_name
         ,a.consume_time;

---
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025122513';