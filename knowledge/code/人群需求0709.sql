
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
