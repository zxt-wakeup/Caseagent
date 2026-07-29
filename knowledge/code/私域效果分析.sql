---  总人数	出单人数	出单量	总实收	总优惠	桌均实收	桌均优惠	桌ROI	桌增量ROI	人均实收	人均优惠	人ROI	人增量ROI	召回率
WITH   table0 as (
    SELECT '全单折扣券1' as type,1 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008323) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券1' as type,0 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008363) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券2' as type,1 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008328) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券2' as type,0 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008368) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    )
,
mbr_gp as (
    select type,exp1,count(1) as 总人数 from table0 GROUP BY type,exp1
),
pos_bill as (
    select a.type,a.exp1,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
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
    FROM  table0 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type and a.exp1 = c.exp1
    WHERE b.ds>='${bizday1}' and b.mbr_id is not NULL  GROUP BY a.type,a.exp1,c.总人数
)
SELECT * from pos_bill;
---


---  总人数	出单人数	出单量	总实收	总优惠	桌均实收	桌均优惠	桌ROI	桌增量ROI	人均实收	人均优惠	人ROI	人增量ROI	召回率
WITH   table0 as (
    SELECT '全单折扣券1' as type,1 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008323) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券1' as type,0 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008363) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券2' as type,1 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008328) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    UNION 
        SELECT '全单折扣券2' as type,0 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008368) and ds >'${bizday}'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id
    )
,
mbr_gp as (
    select type,exp1,count(1) as 总人数 from table0 GROUP BY type,exp1
),
pos_bill as (
    select a.type,a.exp1,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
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
    FROM  table0 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type and a.exp1 = c.exp1
    WHERE b.ds>='${bizday1}' and b.mbr_id is not NULL  GROUP BY a.type,a.exp1,c.总人数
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
    LEFT  JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type and a.group = c.group
    WHERE b.ds>=20241122 and b.mbr_id is not NULL  GROUP BY a.group,a.type,c.总人数
)
SELECT * from pos_bill;


--- 
select group,type,sum(actual_bill_money) as 总实收, sum(bill_origin_money - actual_bill_money) as 总优惠, sum(DISTINCT b.mbr_id) as 召回人数,sum(if(b.mbr_id is not null,1,0)) as 出单量
FROM  hzy_ai_phone_mbr1120_e1 a 
left join(
SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df a
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND EXISTS (SELECT 1 from hzy_ai_phone_mbr1120_e1 b where a.mbr_id = b.mbr_id)
and send_time>'2024-11-21 00:00:00' and remark like "%算法外呼实验%" and is_hx='Y') b on a.mbr_id = b.mbr_id
LEFT JOIN edw_prd.dws_mbr_pos_bill_di c ON   b.check_code = c.pos_id;


----
SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df a
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and send_time>'2024-11-21 00:00:00' and remark like "%算法外呼实验%"
and  mbr_id in (select mbr_id from hzy_ai_phone_mbr1120_e1 where group = 1);



---
WITH ta1 as(
SELECT '全单折扣券2' as type,0 as exp1,mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM uds.ads_cdp_segmentations_detail_di
        WHERE id IN (1008368) and ds >'20241101'
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
SELECT  *
FROM    edw_prd.dwd_mbr_new_coupon_record_df a
WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
AND EXISTS (SELECT 1 from ta1 b where a.mbr_id = b.mbr_id)