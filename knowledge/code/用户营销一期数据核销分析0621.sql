
---会员券核销情况
WITH store AS 
(
SELECT store_no
      ,store_code
       ,store_name
       ,province_name
       ,city_name
       ,manager_region_name
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}'
)
,belong_store AS 
(
-- 归属门店
SELECT  mbr_id
        ,belong_store_name
        ,belong_store_code
        ,belong_city_name
        ,belong_province_name
        ,manager_region_name
        ,ds
FROM    (
            SELECT  mbr_id
                    ,belong_store_name
                    ,belong_store_code
                    ,belong_city_name
                    ,belong_province_name
                    ,ds
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds >= '20240617'
        ) AS  t1
LEFT JOIN   (
                SELECT  DISTINCT store_code
                        ,manager_region_name
                FROM    store
            ) AS t2
ON      t1.belong_store_code = t2.store_code
) 
,main AS 
 (
select 
         COALESCE(belong_store.belong_store_name,info.store_name)            AS belong_store_name
        ,COALESCE(belong_store.belong_province_name,info.province_name)      AS belong_province_name
        ,COALESCE(belong_store.manager_region_name,info.manager_region_name) AS manager_region_name
        ,COALESCE(belong_store.belong_city_name,info.city_name)              AS belong_city_name
         ,activity_id              -- 活动id
         ,activity_type
         ,template_id             -- 券模版id(券批次ID)
         ,template_name           
         ,activity_name           -- 活动名称
         ,activity_create_time    -- 活动创建时间
         ,coupon_code             -- 券码
         ,is_hx                   -- 是否核销
         ,check_code              -- 账单编号
         ,verify_reduce_money     -- 优惠金额
         ,t1.mbr_id                  -- 会员id
         ,verifi_time             -- 核销时间 verify_time
         ,hx_shop_id              -- 核销门店ID
         ,send_time               -- 发券时间
from 
 -- 全量的券
 (SELECT  
         activity_id              -- 活动id
         ,activity_type
         ,template_id             -- 券模版id(券批次ID)
         ,template_name
         ,remark AS activity_name -- 活动名称
         ,activity_create_time    -- 活动创建时间
         ,coupon_code             -- 券码
         ,is_hx                   -- 是否核销
         ,check_code              -- 账单编号
         ,verify_reduce_money     -- 优惠金额
         ,mbr_id                  -- 会员id
         ,DATEADD(verifi_time,-8,'HH') AS verifi_time -- 核销时间
         ,hx_shop_id
         ,DATEADD(send_time,-8,'HH')   AS send_time -- 发券时间
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%'
 ) AS t1 
 LEFT OUTER JOIN store AS info 
ON t1.hx_shop_id = info.store_no
LEFT OUTER JOIN belong_store
ON      t1.mbr_id = belong_store.mbr_id
AND     TO_CHAR(DATEADD(t1.send_time,-1,'dd'),'yyyymmdd') = belong_store.ds
 -- 只选取(发券时间)创建时间在20230101之后发的券
)
SELECT activity_name  
      ,COUNT(1) AS "汇总数"
      ,COUNT(DISTINCT 会员编码) AS "涉及会员人数"
      ,COUNT(DISTINCT main.mbr_id) AS "领券人数"
      ,COUNT(DISTINCT IF(main.is_hx = 'Y',check_code,NULL)) AS "核销账单"
      ,COUNT(DISTINCT IF(main.is_hx = 'Y',mbr_id,NULL)) AS "核销人数"
      ,ROUND(COUNT(DISTINCT IF(main.is_hx = 'Y',mbr_id,NULL))/COUNT(DISTINCT main.mbr_id)*100,2) AS "核销占比"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN main
       ON a.会员编码 = main.mbr_id
WHERE 是否发券 = '1'
GROUP BY activity_name
;

SELECT *
FROM volce_cdp.ads_cdp_mbr_message_push_record_df
WHERE ds = 20240620
  AND activity_name LIKE '%算法%'
  AND status = '1'


-----原始实验对照 前后7天完单情况
SELECT ds
      ,COUNT(1) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(account_money_date) AS "当天消费金额"
      ,SUM(reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds <= 20240620
      AND b.ds >= 20240610
GROUP BY 是否发券,ds
;

------cdp剔除后 实验组 前后7天完单情况
SELECT ds
      ,COUNT(1) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(account_money_date) AS "当天消费金额"
      ,SUM(reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds <= 20240620
      AND b.ds >= 20240610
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
GROUP BY 是否发券,ds
;

----对照组剔除券因素后下单情况
WITH coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240617 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240617
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240618 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240618
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240619 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240619
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240620 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240620
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <= 20240620
      AND ds >= 20240610
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT b.ds
      ,COUNT(1) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds <= 20240620
      AND b.ds >= 20240610
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE 是否发券 = '0'
  AND NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.会员编码 = coupons_lifespan.mbr_id
                    )
GROUP BY 是否发券,b.ds
;

SELECT *
FROM edw_prd.dws_mbr_pos_bill_di
WHERE mbr_id = 'n-11048638'
 AND ds <= 20240620
      AND ds >= 20240610

SELECT mbr_id
      ,bill_money
      ,bill_origin_money
      ,account_money
      ,reduce_money
FROM edw_prd.dws_mbr_pos_bill_di
WHERE ds = 20240620
;

-----门店过滤人群
drop table uat.mbr_user_gl_0617_new;
CREATE TABLE uat.mbr_user_gl_0617_new AS 
SELECT mbr_id
FROM cmdm.dim_mbr_private_basic AS a
JOIN uat.mbr_user_gl_0617 AS b
  ON a.unionid = b.dept_user_id
WHERE ds = 20240620 
GROUP BY mbr_id
  ;


---剔除门店过滤人群数据比对 实验组 前后7天完单情况
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <= 20240620
      AND ds >= 20240610
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT b.ds
      ,COUNT(1) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds <= 20240620
      AND b.ds >= 20240610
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
GROUP BY 是否发券,b.ds
;


--------------------------------------用户营销数据回测-------------------------------------------
--- 实验组
--1. 最终触发实验组（10万）
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额 
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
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
GROUP BY 是否发券
;

--2. 触达失败（2万）
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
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
GROUP BY 是否发券
;

--3. cdp过滤（5万）

WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
      AND 是否发券 = '1'
GROUP BY 是否发券
;


--- 对照组
--1. 剔除掉有任意券人群（4万）

----对照组剔除券因素后下单情况
WITH coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240617 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240617
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240618 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240618
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240619 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240619
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240620 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240620
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240621 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240621
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240622 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240622
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240623 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240623
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE 是否发券 = '0'
  AND NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.会员编码 = coupons_lifespan.mbr_id
                    )
GROUP BY 是否发券
;
--2. 所有对照组人群(7万)
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
      AND 是否发券 = '0'
GROUP BY 是否发券
;

--- 提前过滤
--1. 30天有出单的用户（700）

WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = 20240617
)
,zz AS (SELECT   会员编码
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                AND 是否有券 = '无券'
                --AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM zz AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds  
;

--2. 近7天内触达用户（1.2万）

WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = 20240617
)
,zz AS (SELECT   会员编码
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                --AND 是否有券 = '无券'
                --AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM zz AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds  
;

--3. 企微用户

WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = 20240617
)
,zz AS (SELECT   会员编码
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '是'
               -- AND 7天内触达 = '否'
                --AND 是否有券 = '无券'
                --AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM zz AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds  
;

--- 非企微用户
WITH  zz AS (SELECT   会员编码
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '否'
               -- AND 7天内触达 = '否'
                --AND 是否有券 = '无券'
                --AND 近30天是否完单 = '否'
                --AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM zz AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds   
;
--1. 有券用户
--2. 没券用户
WITH  coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240618 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240618
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240619 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240619
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240620 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240620
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240621 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240621
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240622 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240622
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240623 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240623
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240624 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240624
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240625 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240625
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240626 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240626
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240627 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240627
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240628 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240628
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240629 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240629
  --OR
  --REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240630 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240630
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,zz AS (SELECT   会员编码
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '否'
               -- AND 7天内触达 = '否'
                --AND 是否有券 = '无券'
                --AND 近30天是否完单 = '否'
                --AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM zz AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds  
WHERE NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.会员编码 = coupons_lifespan.mbr_id
                    )
;


------------------------------------------补充需求----------------------------------------
 
--创建触发实验组&对照组无券人群
---sydz_0617
drop table uat.sydz_0701;
CREATE TABLE uat.sydz_0701 AS 
WITH coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240617 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240617
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240618 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240618
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240619 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240619
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240620 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240620
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240621 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240621
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240622 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240622
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240623 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240623
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240624 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240624
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240625 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240625
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240626 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240626
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240627 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240627
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240628 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240628
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240629 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240629
  OR
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240630 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240630
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
SELECT a.会员编码,'0' AS flog
FROM uat.mbr_user_new_0617 AS a 
WHERE 是否发券 = '0'
  AND NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.会员编码 = coupons_lifespan.mbr_id
                    ) 
UNION ALL
SELECT 会员编码,'1' AS flog
FROM uat.mbr_user_new_0617 AS a 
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
;

SELECT flog,count(1)
FROM uat.sydz_0701
GROUP BY flog
;

-----沉默等级 
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT 沉默等级,DECODE(flog,'0','对照组无券人群','1','实验组人群') AS "人群"
      ,COUNT(DISTINCT a.会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM mbr_user_0617 AS a 
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
JOIN uat.sydz_0701 AS b
  ON a.会员编码 = b.会员编码 
GROUP BY 沉默等级,flog
;
--会员等级
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT 会员等级,DECODE(flog,'0','对照组无券人群','1','实验组人群') AS "人群"
      ,COUNT(DISTINCT a.会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM mbr_user_0617 AS a 
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
JOIN uat.sydz_0701 AS b
  ON a.会员编码 = b.会员编码 
GROUP BY 会员等级,flog
;

--优惠权重分组
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT 优惠权重分组,DECODE(flog,'0','对照组无券人群','1','实验组人群') AS "人群"
      ,COUNT(DISTINCT a.会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM mbr_user_0617 AS a 
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
JOIN uat.sydz_0701 AS b
  ON a.会员编码 = b.会员编码 
GROUP BY 优惠权重分组,flog
;

--会员时长分组
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT 会员时长分组,DECODE(flog,'0','对照组无券人群','1','实验组人群') AS "人群"
      ,COUNT(DISTINCT a.会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM mbr_user_0617 AS a 
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
JOIN uat.sydz_0701 AS b
  ON a.会员编码 = b.会员编码 
GROUP BY 会员时长分组,flog
;

--折扣券
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT CASE 
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 8 THEN '(算法)满100减8'
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 10 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 10 THEN '(算法)满150减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 15 THEN '(算法)满150减15'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 10 THEN '(算法)满200减10'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 15 THEN '(算法)满200减15'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 20 THEN '(算法)满200减20'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN '(算法)满200减25'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 20 THEN '(算法)满300减20'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN '(算法)满300减30'
                    ELSE '(算法)9折最高抵扣30元' END AS "折扣券"
      ,DECODE(flog,'0','对照组无券人群','1','实验组人群') AS "人群"
      ,COUNT(DISTINCT a.会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
FROM mbr_user_0617 AS a 
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
JOIN uat.sydz_0701 AS b
  ON a.会员编码 = b.会员编码 
GROUP BY CASE 
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 8 THEN '(算法)满100减8'
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 10 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 10 THEN '(算法)满150减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 15 THEN '(算法)满150减15'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 10 THEN '(算法)满200减10'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 15 THEN '(算法)满200减15'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 20 THEN '(算法)满200减20'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN '(算法)满200减25'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 20 THEN '(算法)满300减20'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN '(算法)满300减30'
                    ELSE '(算法)9折最高抵扣30元' END,flog
;

