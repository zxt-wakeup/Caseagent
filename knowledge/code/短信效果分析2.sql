
--1697167
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008228,1008229,1008230,1008231) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
select COUNT(1) from table0;

--
---  总人数	出单人数	出单量	总实收	总优惠	桌均实收	桌均优惠	桌ROI	桌增量ROI	人均实收	人均优惠	人ROI	人增量ROI	召回率
--- 
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008228,1008229,1008230,1008231) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table05555 as (
SELECT mbr_id FROM(
SELECT a.mbr_id,b.activity_name FROM table0 a left JOIN (SELECT
  member_id,
  activity_id,
  activity_name,
  message_type,
  status,
  send_time,
  errcontent,
  cdp_group_id,
  mbr_mobile,
  etl_time,
  ds
 FROM uds.ads_cdp_mbr_message_push_record_df
 WHERE ds = '20241209' and status=1) b
ON a.mbr_id = b.member_id WHERE b.activity_name like "%沉默会员%") GROUP BY mbr_id
),
table02 as (
    select mbr_id from  table05555 where RAND(12345)<0.2
)
,
table01 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 
        1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table03 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" 
),
table1 as(
--    SELECT mbr_id,substr(remark,-4) as type
   SELECT mbr_id,'实验' as type
    FROM  table03 
    UNION 
    SELECT mbr_id,'对照' as type from table0 a where EXISTS (SELECT 1 FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员%" and a.mbr_id = e1.mbr_id)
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
    WHERE b.ds>=20241118 and b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;

---
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008228,1008229,1008230,1008231) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)    
,
table05555 as (
SELECT mbr_id FROM(
SELECT a.mbr_id,b.activity_name FROM table0 a left JOIN (SELECT
  member_id,
  activity_id,
  activity_name,
  message_type,
  status,
  send_time,
  errcontent,
  cdp_group_id,
  mbr_mobile,
  etl_time,
  ds
 FROM uds.ads_cdp_mbr_message_push_record_df
 WHERE ds = '20241209' and status=1) b
ON a.mbr_id = b.member_id WHERE b.activity_name like "%沉默会员%") GROUP BY mbr_id
),
table02 as (
    select mbr_id from  table05555 where RAND(12345)<0.2
)
,
table01 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 
        1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds =20241118
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table03 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" 
),
table04 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%"  and  EXISTS (select 1 from table01 b where e1.mbr_id = b.mbr_id)
)
,
-- table1 as(
-- --    SELECT mbr_id,substr(remark,-4) as type
--    SELECT mbr_id,'实验' as type,'20241118' as send
--     FROM  table04 
--     UNION 
--     SELECT mbr_id,'对照' as type,'20241120'as send from table0 a where EXISTS (SELECT 1 FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
--                 WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
--                             and remark like "%总部发起-沉默会员%" and remark not like "%总部发起-沉默会员-算法%" and a.mbr_id = e1.mbr_id)
-- )
table1 as(
--    SELECT mbr_id,substr(remark,-4) as type
   SELECT mbr_id,'实验' as type,'20241118' as send
    FROM  table01 
    UNION 
    SELECT mbr_id,'对照' as type,'20241120'as send from table0 a 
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
    WHERE b.ds>=20241118 and b.ds>=a.send and b.ds<= REPLACE(SUBSTR(DATEADD(TO_DATE(a.send,'yyyymmdd'),30,'dd'),1,10),'-','') and  b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;

-- 整体对比 券选

SELECT
  substr(
    concat(
      substr(split('2024-11-20 11:41:00~2024-11-27 11:41:00', ' ')[0], 1, 4),
      substr(split('2024-11-20 11:41:00~2024-11-27 11:41:00', ' ')[0], 6, 2),
      substr(split('2024-11-20 11:41:00~2024-11-27 11:41:00', ' ')[0], 9, 2)
    ),
    1,
    8
  ) as formatted_date;
--

WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008228,1008229,1008230,1008231) and ds =20241119
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table05555 as (
SELECT mbr_id FROM(
SELECT a.mbr_id,b.activity_name FROM table0 a left JOIN (SELECT
  member_id,
  activity_id,
  activity_name,
  message_type,
  status,
  send_time,
  errcontent,
  cdp_group_id,
  mbr_mobile,
  etl_time,
  ds
 FROM uds.ads_cdp_mbr_message_push_record_df
 WHERE ds = '20241209' and status=1) b
ON a.mbr_id = b.member_id WHERE b.activity_name like "%沉默会员%") GROUP BY mbr_id
),
table02 as (
    select mbr_id from  table05555 where RAND(12345)<0.2
)
,
table01 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 
        1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds =20241118
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table03 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" 
),
table04 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%"  and EXISTS (select 1 from table01 b where e1.mbr_id = b.mbr_id)
)
,
table1 as(
--    SELECT mbr_id,substr(remark,-4) as type
   SELECT mbr_id,'实验' as type
    FROM  table01
    UNION 
    SELECT mbr_id,'对照' as type from table0 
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
    WHERE b.ds>=20241118 and b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;


-- 换下对照组
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008117) and ds >20241111 and ds<=20241209
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)    
,
table05555 as (
SELECT mbr_id FROM(
SELECT a.mbr_id,b.activity_name FROM table0 a left JOIN (SELECT
  member_id,
  activity_id,
  activity_name,
  message_type,
  status,
  send_time,
  errcontent,
  cdp_group_id,
  mbr_mobile,
  etl_time,
  ds
 FROM uds.ads_cdp_mbr_message_push_record_df
 WHERE ds = '20241209' and status=1) b
ON a.mbr_id = b.member_id WHERE b.activity_name not like "%沉默会员%") GROUP BY mbr_id
),
table02 as (
    select mbr_id from  table05555 where RAND(12345)<0.2
)
,
table01 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 
        1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds =20241118
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table03 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" 
),
table04 as(
    SELECT mbr_id,remark FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%"  and  EXISTS (select 1 from table01 b where e1.mbr_id = b.mbr_id)
)
,
-- table1 as(
-- --    SELECT mbr_id,substr(remark,-4) as type
--    SELECT mbr_id,'实验' as type,'20241118' as send
--     FROM  table04 
--     UNION 
--     SELECT mbr_id,'对照' as type,'20241120'as send from table0 a where EXISTS (SELECT 1 FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
--                 WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
--                             and remark like "%总部发起-沉默会员%" and remark not like "%总部发起-沉默会员-算法%" and a.mbr_id = e1.mbr_id)
-- )
table1 as(
   SELECT a.mbr_id,1 as type,'20241118' as send
--    SELECT mbr_id,'实验' as type,'20241118' as send
    FROM  table04 a  
    UNION 
SELECT mbr_id,0 as type,'20241118'as send from table02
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
    WHERE b.ds>=20241118 and b.ds>=a.send and b.ds<= REPLACE(SUBSTR(DATEADD(TO_DATE(a.send,'yyyymmdd'),30,'dd'),1,10),'-','') and  b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;

--
SELECT 
    order_date,
    to_json(map_agg(sale_date,fc_list)) AS date_type_list
    FROM 
    (
        select
        '${today}' as order_date,
        CONCAT('[', if(day_of_week_name in ('星期六','星期日') AND is_working_day = 0,1,0) ,',',is_holiday,',',is_solar_term,',',holiday_type,']') AS fc_list
        ,to_char(date_time,'yyyymmdd') as sale_date 
        from 
        cmdm.dim_date_ya
        WHERE 
        to_char(DATE_ADD(date_time,2),'yyyymmdd') >= '${today}'
        and to_char(DATE_ADD(date_time, -16),'yyyymmdd') <= '${today}'
        and to_char(date_time,'yyyymmdd')!='20241225'
union  
    SELECT '${today}' as order_date,
        CONCAT('[', if(day_of_week_name in ('星期六','星期日') AND is_working_day = 0,1,0) ,',',1,',',0,',',3,']') AS fc_list
        ,to_char(date_time,'yyyymmdd') as sale_date 
        from 
        cmdm.dim_date_ya
        WHERE 
        to_char(DATE_ADD(date_time,2),'yyyymmdd') >= '${today}'
        and to_char(DATE_ADD(date_time, -16),'yyyymmdd') <= '${today}'
        and to_char(date_time,'yyyymmdd')='20241225'
    ) tmp
    GROUP BY order_date;
--
 select
        '${today}' as order_date,
        CONCAT('[', if(day_of_week_name in ('星期六','星期日') AND is_working_day = 0,1,0) ,',',is_holiday,',',is_solar_term,',',holiday_type,']') AS fc_list
        ,to_char(date_time,'yyyymmdd') as sale_date 
        from 
        cmdm.dim_date_ya
        WHERE 
        to_char(DATE_ADD(date_time,2),'yyyymmdd') >= '${today}'
        and to_char(DATE_ADD(date_time, -16),'yyyymmdd') <= '${today}'
        and to_char(date_time,'yyyymmdd')!='20241225'
union  
    SELECT '${today}' as order_date,
        CONCAT('[', if(day_of_week_name in ('星期六','星期日') AND is_working_day = 0,1,0) ,',',1,',',0,',',3,']') AS fc_list
        ,to_char(date_time,'yyyymmdd') as sale_date 
        from 
        cmdm.dim_date_ya
        WHERE 
        to_char(DATE_ADD(date_time,2),'yyyymmdd') >= '${today}'
        and to_char(DATE_ADD(date_time, -16),'yyyymmdd') <= '${today}'
        and to_char(date_time,'yyyymmdd')='20241225'
    ;