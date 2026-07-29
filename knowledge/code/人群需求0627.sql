--1、实验组，是否领取，是否用券（用我们券/用别人券/无用券），出单量，实际收入，优惠金额
--- 实验组 领取 所有 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT  mbr_id
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
       ,SUM(c.bill_count_date) AS "完单量"
       ,SUM(c.account_money_date) AS "实收消费金额" 
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;

SELECT  *
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%'
 AND mbr_id IN ('n-30076148','1-17799383577')
--------------分母
WITH lq AS (
    SELECT  mbr_id
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
,COUNT(1)
FROM uat.mbr_user_new_0617 AS a 
WHERE --EXISTS(SELECT 1 
      --      FROM volce_cdp.ads_cdp_mbr_message_push_record_df AS c
      --      WHERE ds = 20240617
      --      --AND activity_name LIKE '%算法%'
      --      --AND activity_name NOT LIKE '%测试%'
      --      AND status = '1'
      --      AND a.会员编码 = c.member_id
      --      AND activity_id IN ('11554','11556','11558','11560','11562','11564','11566','11569','11571','11573','11575')
      --      --GROUP BY activity_name
      --      )
  --AND NOT EXISTS (SELECT 1
  --                FROM uat.mbr_user_gl_0617_new AS c
  --                WHERE a.会员编码 = c.mbr_id
  --                )
 EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
AND 是否发券 = '1'
;
--- 实验组 领取 用我们券 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    AND remark LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND is_hx = 'Y'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;
--- 实验组 领取 用别人券 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(verifi_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    AND remark NOT LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    AND NOT EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    AND remark LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 --AND is_hx = 'Y'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;
--- 实验组 领取 无用券 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND NOT EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(verifi_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    --AND remark NOT LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 --AND is_hx = 'Y'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;

------------------未领取券
--- 实验组 未领取 所有 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT  mbr_id
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark NOT LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;
---分母

WITH 
lq AS (
    SELECT  mbr_id
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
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
  AND NOT EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;
--- 实验组 未领取 用别人券 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(verifi_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    --AND remark NOT LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 --AND is_hx = 'Y'
 AND remark NOT LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;
--- 实验组 未领取 无用券 出单量，实际收入，优惠金额
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND NOT EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(verifi_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y'
                    --AND remark NOT LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 --AND is_hx = 'Y'
 AND remark NOT LIKE '%算法%'
)
SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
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
  AND EXISTS (SELECT 1
                  FROM lq AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
;





--2、对照组，是否有券，是否用券，出单量，实际收入，优惠金额
--所有对照组
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE 是否发券 = '0'
;
--分母 
SELECT COUNT(DISTINCT 会员编码) AS "会员数量" 
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617 
WHERE 是否发券 = '0'
;
----对照组 有券 用券  
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '20240617'
                    AND is_hx = 'Y'
                    --AND remark LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '20240617'
 --AND is_hx = 'Y'
)
SELECT COUNT(DISTINCT a.`会员编码`) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.`会员编码` = b.mbr_id
      AND b.ds >= 20240617 
JOIN u_va_date AS c
       ON a.`会员编码` = c.mbr_id
      AND b.ds = c.ds 
WHERE 是否发券 = '0'
  AND EXISTS (SELECT 1
                  FROM lq
                  WHERE a.`会员编码` = lq.mbr_id
                  )
;
----对照组 有券 不用券
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND NOT EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '20240617'
                    AND is_hx = 'Y'
                    --AND remark LIKE '%算法%'
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
,lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '20240617'
 --AND is_hx = 'Y'
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"
      ,SUM(c.bill_count_date) AS "当天完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE 是否发券 = '0'
  AND EXISTS (SELECT 1
                  FROM lq
                  WHERE a.会员编码 = lq.mbr_id
                  )
;
---分母

WITH lq AS (
    SELECT mbr_id
           ,check_code
        --  ,row_number()over(PARTITION BY TO_CHAR(send_time,'yyyymmdd'),activity_id,activity_name,template_id,template_name,activity_type,hx_shop_id, check_code order by verifi_time asc ) AS rn 
 FROM    edw_prd.dwd_mbr_new_coupon_record_df
 WHERE   ds = '${bizdate}'
 AND     REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '20240617'
 --AND is_hx = 'Y'
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量" 
FROM uat.mbr_user_new_0617 AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617 
WHERE 是否发券 = '0'
  AND EXISTS (SELECT 1
                  FROM lq
                  WHERE a.会员编码 = lq.mbr_id
                  )
;

--3、命中沉默用户标签的 950万，保留历史完单5单及以上的用户，剩余240万
--保留优惠敏感度前中的用户，还有216万 这两组用户对应的出单，收入和优惠
---命中沉默用户标签 
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
SELECT COUNT(1) AS "沉默用户"
      ,SUM(IF(a.bill_count IN ('4','5','6'),1,0)) AS "完单分组5单以上的用户"
      ,SUM(IF(a.bill_count IN ('4','5','6') AND a.average_pro_zb IN ('1','2'),1,0)) AS "且优惠敏感度为前中"
FROM alg_prd.dws_mbr_marketing_df AS a 
LEFT JOIN cm
       ON a.mbr_id = cm.mbr_id
WHERE a.ds = '20240616'
  AND cm.silent <> '否'                --沉默用户
  --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
  --AND a.average_pro_zb IN ('1','2')   --优惠敏感度为前中
  AND cm.is_stu IS NULL 
  AND cm.is_emp IS NULL 
  AND cm.is_hkh = 0
;

-----沉默用户中完单分组未满5单以上
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count NOT IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
;
-----沉默用户中完单分组未满5单以上 中无券消费用户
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
,cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count NOT IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
WHERE NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
;
-----沉默用户中完单分组未满5单以上 中无券消费用户 分母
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
,cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count NOT IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617 
WHERE NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
;




-----沉默用户中完单分组5单以上 优惠敏感度为后
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
;
-----沉默用户中完单分组5单以上 优惠敏感度为后 其中无券用户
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
,cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额"
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
WHERE NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
;
-----沉默用户中完单分组5单以上 优惠敏感度为后 其中无券用户分母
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
,cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,wm AS (
    SELECT a.mbr_id
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent <> '否'                --沉默用户
    AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
) 
SELECT  COUNT(DISTINCT a.mbr_id) AS "会员数量" 
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617 
WHERE NOT EXISTS(SELECT 1 FROM coupons_lifespan
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
;

--4、按照四海业务卡的人群，剔除超出出单周期+1倍标准差的用户，区分一下是否企微用户
--看两组用户对应的用户量，在实验期的出单量，用券出单量，收入金额，优惠金额

---黑海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '20240616'
        GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds = 20240617
    AND account_money > 0
    AND this_last_interval_days > 37 --上次消费距今时间
    GROUP BY mbr_id
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = '${bizdate}'
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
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
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    JOIN zjcd  --剔除近七天触达用户
      ON a.mbr_id = zjcd.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '黑海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

---金海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '${bizdate}'
        GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds = 20240617
    AND account_money > 0
    AND this_last_interval_days > 78 --上次消费距今时间
    GROUP BY mbr_id
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = '${bizdate}'
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240617 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240617
   )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    JOIN zjcd  --剔除近七天触达用户
      ON a.mbr_id = zjcd.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '金海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

---银海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '${bizdate}'
        GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds = 20240617
    AND account_money > 0
    AND this_last_interval_days > 155 --上次消费距今时间
    GROUP BY mbr_id
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = '${bizdate}'
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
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
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    JOIN zjcd  --剔除近七天触达用户
      ON a.mbr_id = zjcd.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '银海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

--红海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '${bizdate}'
        GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds = 20240617
    AND account_money > 0
    AND this_last_interval_days > 180 --上次消费距今时间
    AND this_last_interval_days <= 360 --上次消费距今时间
    GROUP BY mbr_id
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = '${bizdate}'
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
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
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    JOIN zjcd  --剔除近七天触达用户
      ON a.mbr_id = zjcd.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '红海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

---------------------------------------------大口径 以617当天状态为准--------------------------------------

--4、按照四海业务卡的人群，剔除超出出单周期+1倍标准差的用户，区分一下是否企微用户
--看两组用户对应的用户量，在实验期的出单量，用券出单量，收入金额，优惠金额

---黑海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '20240616'
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 37 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '黑海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;
---分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '20240616'
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 37 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '黑海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

---金海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 78 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
   )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '金海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;
---分母
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 78 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
   )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '金海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

---银海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 155 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '银海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

---分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 155 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '银海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

--红海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 180 --上次消费距今时间
    AND max_bill_getdate <= 360 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '红海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

--分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 180 --上次消费距今时间
    AND max_bill_getdate <= 360 --上次消费距今时间
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '红海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    )
    AND NOT EXISTS(SELECT 1 FROM zjcd --剔除近七天触达用户
                  WHERE a.mbr_id = zjcd.mbr_id
                    )
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;
-------------------------------------------------不限制近七天触达用户------------------------

---------------------------------------------大口径 以617当天状态为准--------------------------------------

--4、按照四海业务卡的人群，剔除超出出单周期+1倍标准差的用户，区分一下是否企微用户
--看两组用户对应的用户量，在实验期的出单量，用券出单量，收入金额，优惠金额

---黑海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '20240616'
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 37 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '黑海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;
---分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '20240616'
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 37 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '黑海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

---金海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 78 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
   )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '金海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;
---分母
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 78 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
   )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '金海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

---银海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 155 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '银海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
),
u_va_date2 AS (
    SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di AS a
    WHERE ds >= 20240617
    AND account_money > 0
    AND EXISTS(SELECT 1
                    FROM    edw_prd.dwd_mbr_new_coupon_record_df AS b
                    WHERE   b.ds = '${bizdate}'
                    AND     TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
                    AND is_hx = 'Y' 
                    AND a.pos_id = b.check_code
                    AND a.mbr_id = b.mbr_id
                    )
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

---分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
      AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 155 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '银海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

--红海
WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 180 --上次消费距今时间 
      AND max_bill_getdate <= 360 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616
  --AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '红海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
),
u_va_date AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(c.bill_count_date) AS "完单量"
      ,SUM(c.account_money_date) AS "实收消费金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
GROUP BY a.mbr_level_name,is_qw
;

--分母

WITH cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = '20240616' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = 20240616
        GROUP BY mbr_id
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
      AND ds < 20240617
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date_xz AS (
    SELECT mbr_id
    FROM u_va
    WHERE max_bill_getdate > 180 --上次消费距今时间 
      AND max_bill_getdate <= 360 --上次消费距今时间 
),
zjcd AS (    
    SELECT member_id AS mbr_id
    FROM uds.ads_cdp_mbr_message_push_record_df
    WHERE ds = 20240616
    AND status = 1
    AND REPLACE(SUBSTR(send_time,1,10),'-','') >= 20240610 --剔除近7天触达用户
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20240616 
  AND (
  REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= 20240616 AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= 20240616
  )
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id
    WHERE a.ds = '20240616'
    AND cm.silent = '否'                --非沉默用户
    AND a.mbr_level_name = '红海'
    --AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
    --AND a.average_pro_zb NOT IN ('1','2')   --优惠敏感度为前中
    AND cm.is_stu IS NULL 
    AND cm.is_emp IS NULL 
    AND cm.is_hkh = 0
    AND NOT EXISTS(SELECT 1 FROM coupons_lifespan --剔除账户中有优惠券的用户
                  WHERE a.mbr_id = coupons_lifespan.mbr_id
                    ) 
    GROUP BY a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') 
) 
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量"  
FROM wm AS a  
GROUP BY a.mbr_level_name,is_qw
;

--"1.当前身份为黑海
--2.最近一次消费时间≥37天
--3.剔除账号内有优惠券和7天内精准营销触达过的用户
--4.剔除大学生"
--金海 最近一次消费时间≥78天 
--银海 最近一次消费时间≥155天
--红海 最近一次消费时间 180天 <=360天

全口径
出单周期+一倍标准差之内用户
分四海出一个出单周期平均值


--出单周期+一倍标准差之内用户
WITH u_va AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count  --历史完单量
        ,SUM(account_money) AS account_money
        --,SUM(account_money)/COUNT(1) AS avg_money
        ,AVG(account_money) AS avg_money
        ,MAX(account_money) AS max_account_money
        ,MIN(bill_time) AS min_bill_time
        ,MAX(bill_time) AS max_bill_time
        ,ROUND(stddev(this_last_interval_days),2) AS psd
        ,ROUND(stddev(account_money),2) AS account_money_psd
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate
        ,SUM(reduce_money) AS reduce_money
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS average_reduce_money
        ,ROUND(AVG(reduce_money),4) AS avg_reduce_money
        ,MAX(reduce_money) AS max_reduce_money
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '20210501' 
      AND ds < '20240617' 
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
      AND ds <= 20240630
    AND account_money > 0
    GROUP BY mbr_id
)
SELECT  COUNT(1) AS "会员数量" 
       ,COUNT(DISTINCT a.mbr_id) AS "会员数量" 
       ,COUNT(DISTINCT c.mbr_id) AS "下单会员数量" 
       ,SUM(c.bill_count_date) AS "完单量"
       ,SUM(c.account_money_date) AS "实收消费金额" 
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM alg_prd.dwd_mbr_marketing_df AS a
JOIN u_va AS b  
       ON a.mbr_id = b.mbr_id
LEFT JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
WHERE a.ds = 20240617
  AND a.bill_cycle + dissipate_psd > b.max_bill_getdate
  AND a.bill_cycle < b.max_bill_getdate
  AND a.dissipate_psd > 0
  AND a.bill_cycle  > 0
  AND b.bill_count > 1
;

---分四海出一个出单周期平均值
WITH u_va AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count  --历史完单量
        ,SUM(account_money) AS account_money
        --,SUM(account_money)/COUNT(1) AS avg_money
        ,AVG(account_money) AS avg_money
        ,MAX(account_money) AS max_account_money
        ,MIN(bill_time) AS min_bill_time
        ,MAX(bill_time) AS max_bill_time
        ,ROUND(stddev(this_last_interval_days),2) AS psd
        ,ROUND(stddev(account_money),2) AS account_money_psd
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate
        ,SUM(reduce_money) AS reduce_money
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS average_reduce_money
        ,ROUND(AVG(reduce_money),4) AS avg_reduce_money
        ,MAX(reduce_money) AS max_reduce_money
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '20210501' 
      AND ds < '20240617' 
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
      AND ds <= 20240630
    AND account_money > 0
    GROUP BY mbr_id
)
SELECT  mbr_level_name
       ,COUNT(1) AS "会员数量" 
       ,SUM(bill_cycle)/COUNT(1) AS "出单周期平均值"
       ,AVG(bill_cycle) AS "出单周期平均值"
       ,COUNT(DISTINCT a.mbr_id) AS "会员数量" 
       ,COUNT(DISTINCT c.mbr_id) AS "下单会员数量" 
       ,SUM(c.bill_count_date) AS "完单量"
       ,SUM(c.account_money_date) AS "实收消费金额" 
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM alg_prd.dwd_mbr_marketing_df AS a
LEFT JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
JOIN u_va AS b  
       ON a.mbr_id = b.mbr_id
WHERE a.ds = 20240617
  AND a.dissipate_psd > 0
  AND a.bill_cycle  > 0
  AND b.bill_count > 1
GROUP BY mbr_level_name
;
---分四海出一个出单周期平均值
WITH u_va AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count  --历史完单量
        ,SUM(account_money) AS account_money
        --,SUM(account_money)/COUNT(1) AS avg_money
        ,AVG(account_money) AS avg_money
        ,MAX(account_money) AS max_account_money
        ,MIN(bill_time) AS min_bill_time
        ,MAX(bill_time) AS max_bill_time
        ,ROUND(stddev(this_last_interval_days),2) AS psd
        ,ROUND(stddev(account_money),2) AS account_money_psd
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate
        ,SUM(reduce_money) AS reduce_money
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS average_reduce_money
        ,ROUND(AVG(reduce_money),4) AS avg_reduce_money
        ,MAX(reduce_money) AS max_reduce_money
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '20210501' 
      AND ds < '20240617' 
    AND account_money > 0
    GROUP BY mbr_id
),
u_va_date AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
      AND ds <= 20240630
    AND account_money > 0
    GROUP BY mbr_id
)
SELECT COUNT(1) AS "会员数量" 
       ,SUM(bill_cycle)/COUNT(1) AS "出单周期平均值"
       ,AVG(bill_cycle) AS "出单周期平均值"
       ,COUNT(DISTINCT a.mbr_id) AS "会员数量" 
       ,COUNT(DISTINCT c.mbr_id) AS "下单会员数量" 
       ,SUM(c.bill_count_date) AS "完单量"
       ,SUM(c.account_money_date) AS "实收消费金额" 
      --,SUM(c.coupon_money_date) AS "券优惠金额"
      --,SUM(c.reduce_money_date) AS "剔除券优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM alg_prd.dwd_mbr_marketing_df AS a
LEFT JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
JOIN u_va AS b  
       ON a.mbr_id = b.mbr_id
WHERE a.ds = 20240617
  AND a.dissipate_psd > 0
  AND a.bill_cycle  > 0
  AND b.bill_count > 1 
;
