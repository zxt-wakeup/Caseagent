--odps sql 
--********************************************************************--
--创建时间:2024-07-15 09:59:37
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 第一部分黑海
-- 账户内有全场代金券
CREATE table business_target as 
with  id1  AS (SELECT DISTINCT mbr_id as mbr_id
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND  REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240613 -- 有效期大于
  AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240612 -- 有效期大于

  --AND mbr_id = 'n-7786489'
),
-- 近七天触达过 近七天 send过并且 status为1
id2 as (
select member_id from volce_cdp.ads_cdp_mbr_message_push_record_df 
where ds = 20240613 and REPLACE(send_time,'-','') >= '20240606' and status=1
),
id3 as (-- 最后一次消费时间在35天内 -- 
SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
where ds<=20240613 and ds>= replace(cast(date_sub(to_date('2024-06-13'),35) as STRING),'-','')
),
id4 as (select member_id from volce_cdp.ads_cdp_qiwei_account_relation_df where ds=20240613) -- 企微用户
,
black_team as (SELECT mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df a1 -- 3605
    where ds = 20240613 and is_stu is NULL and is_emp is NULL and is_hkh=0 and mbr_level_name='黑海'
    and not EXISTS (SELECT 1 from id1 where id1.mbr_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id2 where id2.member_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id3 where id3.mbr_id=a1.mbr_id)
    and  EXISTS (SELECT 1 from id4 where id4.member_id=a1.mbr_id)
),

-- 第二部分金海 64 未消费
-- 账户内有全场代金券
 id12  AS (SELECT DISTINCT mbr_id as mbr_id
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND  REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240613 -- 有效期大于
  AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240612 -- 有效期大于

  --AND mbr_id = 'n-7786489'
),
-- 近七天触达过 近七天 send过并且 status为1
id22 as (
select member_id from volce_cdp.ads_cdp_mbr_message_push_record_df 
where ds = 20240613 and REPLACE(send_time,'-','') >= '20240606' and status=1
),
id32 as (-- 最后一次消费时间在64天内 -- 
SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
where ds<=20240613 and ds>= replace(cast(date_sub(to_date('2024-06-13'),64) as STRING),'-','')
),
id42 as (select member_id from volce_cdp.ads_cdp_qiwei_account_relation_df where ds=20240613),-- 企微用户

gold_team as (SELECT mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df a1
    where ds = 20240613 and is_stu is NULL and is_emp is NULL and is_hkh=0 and mbr_level_name='金海'
    and not EXISTS (SELECT 1 from id12 where id12.mbr_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id22 where id22.member_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id32 where id32.mbr_id=a1.mbr_id)
    and  EXISTS (SELECT 1 from id42 where id42.member_id=a1.mbr_id)
),



-- 第三部分银海 99 未消费
-- 账户内有全场代金券
id13  AS (SELECT DISTINCT mbr_id as mbr_id
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND  REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240613 -- 有效期大于
  AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240612 -- 有效期大于

  --AND mbr_id = 'n-7786489'
),
-- 近七天触达过 近七天 send过并且 status为1
id23 as (
select member_id from volce_cdp.ads_cdp_mbr_message_push_record_df 
where ds = 20240613 and REPLACE(send_time,'-','') >= '20240606' and status=1
),
id33 as (-- 最后一次消费时间在64天内 -- 
SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
where ds<=20240613 and ds>= replace(cast(date_sub(to_date('2024-06-13'),99) as STRING),'-','')
),
id43 as (select member_id from volce_cdp.ads_cdp_qiwei_account_relation_df where ds=20240613), -- 企微用户

silver_team as (SELECT mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df a1
    where ds = 20240613 and is_stu is NULL and is_emp is NULL and is_hkh=0 and mbr_level_name='银海'
    and not EXISTS (SELECT 1 from id13 where id13.mbr_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id23 where id23.member_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id33 where id33.mbr_id=a1.mbr_id)
    and  EXISTS (SELECT 1 from id43 where id43.member_id=a1.mbr_id)
),


-- 第四部分红海 180 未消费
-- 账户内有全场代金券
id14  AS (SELECT DISTINCT mbr_id as mbr_id
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND  REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','')>= 20240613 -- 有效期大于
  AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240612 -- 有效期大于

  --AND mbr_id = 'n-7786489'
),
-- 近七天触达过 近七天 send过并且 status为1
id24 as (
select member_id from volce_cdp.ads_cdp_mbr_message_push_record_df 
where ds = 20240613 and REPLACE(send_time,'-','') >= '20240606' and status=1
),
id34 as (-- 最后一次消费时间在64天内 -- 
SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
where ds<=20240613 and ds>= replace(cast(date_sub(to_date('2024-06-13'),180) as STRING),'-','')
),
id44 as (select member_id from volce_cdp.ads_cdp_qiwei_account_relation_df where ds=20240613)， -- 企微用户

red_team as (SELECT mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df a1
    where ds = 20240613 and is_stu is NULL and is_emp is NULL and is_hkh=0 and mbr_level_name='红海' --411w
    and not EXISTS (SELECT 1 from id14 where id14.mbr_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id24 where id24.member_id=a1.mbr_id)
    and not EXISTS (SELECT 1 from id34 where id34.mbr_id=a1.mbr_id)
    and  EXISTS (SELECT 1 from id44 where id44.member_id=a1.mbr_id)
),
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额 
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额

    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617 and ds<20240701
    AND account_money > 0
    GROUP BY ds,mbr_id
),
exp_imformation as (
    SELECT  会员编码,是否发券
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617 and b.ds<20240701
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE EXISTS(SELECT 1 
            FROM volce_cdp.ads_cdp_mbr_message_push_record_df AS c
            WHERE ds = 20240620
            --AND activity_name LIKE '%算法%'
            --AND activity_name NOT LIKE '%测试%'
            AND status = '1'
            AND a.会员编码 = c.member_id
            AND activity_id IN ('11554','11556','11558','11560','11562','11564','11566','11569','11571','11573','11575')
            --GROUP BY activity_name
            )
  AND NOT EXISTS (SELECT 1
                  FROM uat.mbr_user_gl_0617_new AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
GROUP BY 是否发券,会员编码
),
-- 假设表B、C、D的结构是相同的
-- CREATE TABLE A AS
-- SELECT * FROM B
-- UNION ALL
-- SELECT * FROM C
-- UNION ALL
-- SELECT * FROM D;
-- select * from red_team
business_audience as (
SELECT * FROM black_team
UNION ALL
SELECT * FROM gold_team
UNION ALL
SELECT * FROM silver_team
UNION ALL 
SELECT * from red_team
)
SELECT * from business_audience
;

SELECT COUNT(1) from business_audience a where EXISTS (SELECT 1 from exp_imformation b where a.mbr_id=b.会员编码)  
;



SELECT count(1) from uat.mbr_user_new_0617;--249700
--- 10w 实验组
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额 
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额

    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617 and ds<20240701
    AND account_money > 0
    GROUP BY ds,mbr_id
)


SELECT  会员编码,是否发券
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617 and b.ds<20240701
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE EXISTS(SELECT 1 
            FROM volce_cdp.ads_cdp_mbr_message_push_record_df AS c
            WHERE ds = 20240620
            --AND activity_name LIKE '%算法%'
            --AND activity_name NOT LIKE '%测试%'
            AND status = '1'
            AND a.会员编码 = c.member_id
            AND activity_id IN ('11554','11556','11558','11560','11562','11564','11566','11569','11571','11573','11575')
            --GROUP BY activity_name
            )
  AND NOT EXISTS (SELECT 1
                  FROM uat.mbr_user_gl_0617_new AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
GROUP BY 是否发券,会员编码

;


CREATE table business_target_package as 
SELECT aa.*,c.mbr_level_name from(
SELECT b.mbr_id,'实验组' as group_type FROM(SELECT  a.id,a.mbr_id FROM uds.ads_cdp_segmentations_detail_di a WHERE  a.id IN 
(
'1004566',
'1004603',
'1004702',
'1004568',
'1004604',
'1004703',
'1004570',
'1004605',
'1004704',
'1004572',
'1004606',
'1004705'
) and  ds=20240717 ) a
LEFT JOIN   
(select mbr_id,unionid
from 
cmdm.dim_mbr_private_basic
where ds = '20240703'---全量表
group by  mbr_id,unionid
) b on a.mbr_id = b.unionid
where b.mbr_id is not NULL 
UNION ALL 
SELECT b.mbr_id ,'对照组' as group_type FROM(SELECT  a.id,a.mbr_id FROM uds.ads_cdp_segmentations_detail_di a WHERE  a.id IN 
(
'1004556',
'1004569',
'1004571',
'1004573'
) and  ds=20240717 ) a
LEFT JOIN   
(select mbr_id,unionid
from 
cmdm.dim_mbr_private_basic
where ds = '20240703'---全量表
group by  mbr_id,unionid
) b on a.mbr_id = b.unionid
where b.mbr_id is not NULL ) aa
LEFT JOIN   (select mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df where ds=20240614) c on aa.mbr_id = c.mbr_id 
;

select group_type,count(1) from business_target_package GROUP BY group_type;