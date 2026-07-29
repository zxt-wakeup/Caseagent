---  总人数	出单人数	出单量	总实收	总优惠	桌均实收	桌均优惠	桌ROI	桌增量ROI	人均实收	人均优惠	人ROI	人增量ROI	召回率
--- 
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008117) and ds >20241111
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
        1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
table03 as(
    SELECT mbr_id FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" 
),
-- table1 as(
--    SELECT mbr_id,1 as type
--     FROM  volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon a where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon')
--     AND  EXISTS (select 1 from table01 b where a.mbr_id = b.mbr_id)
--     UNION 
--     SELECT mbr_id,0 as type from table0 c where
--         not EXISTS (SELECT 1 FROM  volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon b where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon') and  c.mbr_id = b.mbr_id)

-- ),
table1 as(
   SELECT mbr_id,1 as type
    FROM  table03 
    UNION 
    SELECT mbr_id,0 as type from table0 c where
        not EXISTS (SELECT 1 FROM  volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon b where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon') and  c.mbr_id = b.mbr_id)
        and not EXISTS (SELECT mbr_id FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%沉默会员%" and e1.mbr_id = c.mbr_id)
        and  RAND(12345)<0.17
),
-- table1 as(
--    SELECT mbr_id,1 as type
--     FROM  table03 
--     UNION 
--     SELECT mbr_id,0 as type from table05555
--         WHERE  RAND(12345)<0.2
-- )
-- ,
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




--- 用券出单
with mbr_gp as(
   SELECT type,group,count(1) as 总人数
    FROM  hzy_ai_phone_mbr1120_e1 GROUP BY TYPE,GROUP
),
pos_bill as (
    select a.group,a.type,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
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
    FROM  hzy_ai_phone_mbr1120_e1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type and a.group = c.group
    WHERE b.ds>=20241122 and b.mbr_id is not NULL and EXISTS (SELECT 1 FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and is_hx='Y' and e1.check_code = b.pos_id 
                            AND  send_time>'2024-11-21 00:00:00' 
                            and remark like "%算法外呼实验%") 
                GROUP BY a.group,a.type,c.总人数
)
SELECT * from pos_bill;


----
WITH   table0 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008346) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT COUNT(1) from table0;


-- 
with table01 as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds >20241111
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT COUNT(1) FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" and EXISTS (SELECT 1 from table01 d where e1.mbr_id = d.mbr_id) AND activity_status = '进行中';

---
SELECT COUNT(1) FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and remark like "%总部发起-沉默会员-算法%" AND activity_status = '进行中';
---
SELECT COUNT(1) FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
                            and template_id in ( 'h645214123141267456',
    'h646357680587157504',
    'h645341134874271744',
    'h645227792443994112',
    'h645227893380378624',
    'h646359554636193792',
    'h645263047813066752',
    'h646359888949575680',
    'h645263148013948928',
    'h645263248907902976',
    'h645263366270541824',
    'h646361330661883904',
    'h646361540676431872',
    'h646363122641686528',
    'h645227792443994112',
    'h646363932254068736',
    'h646364364206870528',
    'h646364518034759680',
    'h645263047813066752',
    'h645263148013948928',
    'h646365136296509440',
    'G2411191630646749342479835136',
    'h646365254775021568');