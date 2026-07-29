--odps sql 
--********************************************************************--
--创建时间:2023-06-15 13:39:43
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--1.滑移函数 lag ， level_code升高即为升级人数 2.领券统计，可以有字段
--CREATE TABLE uat.Max_birthday_data_all1 LIFECYCLE 1 AS 

SELECT 
c.ds
,Max_cnt
,b.coupon_ant AS Max_coupon_ant
,b.is_coupon_cnt AS Max_is_coupon_cnt
,birthday_cnt
,d.coupon_ant
,d.is_coupon_cnt
--,Max_cnt_3
--,coupon_ant_3
--,is_coupon_cnt_3
--,Max_cnt_2
--,coupon_ant_2
--,is_coupon_cnt_2
FROM 
(
--升级黑海人数
SELECT 
ds
,COUNT(DISTINCT mbr_id) AS Max_cnt
FROM 
(
select  mbr_id
        ,mbr_level_code
        ,ds
        ,LAG(mbr_level_code,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_1
        ,LAG(ds,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_ds
from    cmdm.dim_mbr_basic
where   ds >= '20230429' --最新日期
AND     ds <= '20230630'
AND     mbr_status_code = '0'
AND     mbr_level_code in ('3','4')
)
WHERE mbr_level_code = '4' AND before_1 = '3'
GROUP BY ds
) a 
FULL OUTER JOIN  
(
--领券+是否核销
SELECT
TO_CHAR(send_time,"yyyymmdd") AS ds 
,COUNT(DISTINCT mbr_id ) AS coupon_ant
,COUNT(DISTINCT  CASE WHEN is_hx = 'Y' THEN mbr_id ELSE NULL END ) AS is_coupon_cnt
FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     benefit_type = '0'
AND     remark IN ('2023.05升级黑海','2023.06升级黑海')
AND     send_time BETWEEN '2023-05-01 00:00:00' AND '2023-06-30 23:59:59'
AND     note != '升级礼活动结束自动发放'
GROUP BY TO_CHAR(send_time,"yyyymmdd")
) b  
ON a.ds = b.ds
FULL OUTER JOIN
(
--生日
select  CONCAT('2023',TO_CHAR(birthday_solar,"mmdd")) AS ds ,COUNT(mbr_id) AS birthday_cnt
from    cmdm.dim_mbr_basic
where   ds = MAX_PT ("cmdm.dim_mbr_basic")
AND     mbr_status_code = '0'
AND     birthday_solar IS NOT NULL 
AND     TO_CHAR(birthday_solar,"mmdd") BETWEEN '0501' AND '0630'
GROUP BY CONCAT('2023',TO_CHAR(birthday_solar,"mmdd"))
) c   
ON b.ds = c.ds
FULL OUTER JOIN
(
--领券+是否核销--生日券
SELECT
TO_CHAR(send_time,"yyyymmdd") AS ds 
,COUNT(DISTINCT mbr_id ) AS coupon_ant
,COUNT(DISTINCT  CASE WHEN is_hx = 'Y' THEN mbr_id ELSE NULL END ) AS is_coupon_cnt
FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     benefit_type = '0'
--AND     is_hx = 'Y'
AND     remark IN ('2023.05生日礼','2023.06生日礼')
AND     send_time BETWEEN '2023-05-01 00:00:00' AND '2023-06-30 23:59:59'
GROUP BY TO_CHAR(send_time,"yyyymmdd")
) d  
ON d.ds = c.ds



FULL OUTER JOIN
(
--升级金海人数
SELECT 
ds
,COUNT(DISTINCT mbr_id) AS Max_cnt_3
FROM 
(
select  mbr_id
        ,mbr_level_code
        ,ds
        ,LAG(mbr_level_code,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_1
        ,LAG(ds,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_ds
from    cmdm.dim_mbr_basic
where   ds >= '20230429' --最新日期
AND     ds <= '20230630'
AND     mbr_status_code = '0'
AND     mbr_level_code in ('2','3')
)
WHERE mbr_level_code = '3' AND before_1 = '2'
GROUP BY ds
) f   
ON f.ds = c.ds
FULL OUTER JOIN  
(
--领券+是否核销
SELECT
TO_CHAR(send_time,"yyyymmdd") AS ds 
,COUNT(DISTINCT mbr_id ) AS coupon_ant_3
,COUNT(DISTINCT  CASE WHEN is_hx = 'Y' THEN mbr_id ELSE NULL END ) AS is_coupon_cnt_3
FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     benefit_type = '0'
--AND     is_hx = 'Y'
AND     remark IN ('2023.05升级金海','2023.06升级金海')
AND     note != '升级礼活动结束自动发放'
AND     send_time BETWEEN '2023-05-01 00:00:00' AND '2023-06-30 23:59:59'
GROUP BY TO_CHAR(send_time,"yyyymmdd")
) g     
ON g.ds = c.ds




FULL OUTER JOIN
(
--升级银海人数
SELECT 
ds
,COUNT(DISTINCT mbr_id) AS Max_cnt_2
FROM 
(
select  mbr_id
        ,mbr_level_code
        ,ds
        ,LAG(mbr_level_code,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_1
        ,LAG(ds,1) OVER (PARTITION BY mbr_id ORDER BY ds) AS before_ds
from    cmdm.dim_mbr_basic
where   ds >= '20230429' --最新日期
AND     ds <= '20230630'
AND     mbr_status_code = '0'
AND     mbr_level_code in ('1','2')
)
WHERE mbr_level_code = '2' AND before_1 = '1'
GROUP BY ds
) h     
ON h.ds = c.ds
FULL OUTER JOIN  
(
--领券+是否核销
SELECT
TO_CHAR(send_time,"yyyymmdd") AS ds 
,COUNT(DISTINCT mbr_id ) AS coupon_ant_2
,COUNT(DISTINCT  CASE WHEN is_hx = 'Y' THEN mbr_id ELSE NULL END ) AS is_coupon_cnt_2
FROM    edw_prd.dwd_mbr_coupon_record_df --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     benefit_type = '0'
--AND     is_hx = 'Y'
AND     remark IN ('2023.05升级银海','2023.06升级银海')
AND     send_time BETWEEN '2023-05-01 00:00:00' AND '2023-06-30 23:59:59'
AND     note != '升级礼活动结束自动发放'
GROUP BY TO_CHAR(send_time,"yyyymmdd")
) l        
ON l.ds = c.ds
WHERE c.ds IS NOT NULL 
ORDER BY c.ds