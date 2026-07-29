




-------用户价值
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
        ,DATEDIFF (GETDATE(), MAX(bill_time),'dd') AS max_bill_getdate
        ,SUM(reduce_money) AS reduce_money
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS average_reduce_money
        ,ROUND(AVG(reduce_money),4) AS avg_reduce_money
        ,MAX(reduce_money) AS max_reduce_money
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_1095}' 
    AND account_money > 0
    GROUP BY mbr_id
)
,u_va_reduce AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_reduce_money_count  --优惠订单数量
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS reduce_money_pro  
        ,ROUND(SUM(reduce_money)/COUNT(1),4) AS reduce_money_book_pro      
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_1095}' 
    AND reduce_money > 0
    GROUP BY mbr_id
)
,u_va_3 AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_3  --近三个月完单量
        ,SUM(account_money) AS account_money_3
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_90}'
    --AND mbr_id = '0100000051171607'
    AND account_money > 0
    GROUP BY mbr_id
)
,u_va_date AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds = '${bizdate}'
    --AND mbr_id = '0100000051171607'
    AND account_money > 0
    GROUP BY mbr_id
)
,u_va_3_last_mon AS (
    SELECT mbr_id
          ,last_account_money
          ,bill_time
    FROM (SELECT mbr_id
                ,account_money AS last_account_money
                ,bill_time
                ,row_number() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC) AS rn
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds >= '${bizdate_90}'
            --AND mbr_id = 'n-7786489'
            AND account_money > 0)
    WHERE rn = 1
) 
,mbr_dish AS (
    SELECT mbr_id
          ,dish_code
          ,dish_name
    FROM (SELECT mbr_id
                ,dish_code
                ,dish_name
                ,row_number() OVER (PARTITION BY mbr_id ORDER BY dish_num DESC) AS rn
            FROM (SELECT mbr_id
                        ,dish_code
                        ,MAX(dish_name) AS dish_name
                        ,COUNT(1) AS dish_num 
                    FROM edw_prd.dwd_trd_order_di
                    WHERE ds >= '${bizdate_1095}'
                    AND dish_type = '1'
                    AND dish_price > 0
                    AND dish_name NOT LIKE '%自选%'
                    --AND mbr_id = 'n-7786489'
                    AND dish_code IS NOT NULL
                    GROUP BY mbr_id,dish_code))
    WHERE rn = 1    
)
,coupons AS (
    SELECT mbr_id
      ,COUNT(1) AS coupons_count
      ,SUM(IF(is_hx = 'Y',1,0)) AS is_hx
      ,ROUND(SUM(IF(is_hx = 'Y',1,0))/COUNT(1),4) AS hx_pro
      ,SUM(IF(coupon_price <= 20,1,0)) AS min_coupons
      ,SUM(IF(coupon_price <= 20 AND is_hx = 'Y',1,0)) AS min_coupons_hx
      ,ROUND(SUM(IF(coupon_price <= 20 AND is_hx = 'Y',1,0))/SUM(IF(coupon_price <= 20,1,0)),4) AS min_coupons_hx_pro
      ,SUM(IF(coupon_price > 20,1,0)) AS max_coupons
      ,SUM(IF(coupon_price > 20 AND is_hx = 'Y',1,0)) AS max_coupons_hx
      ,ROUND(SUM(IF(coupon_price > 20 AND is_hx = 'Y',1,0))/SUM(IF(coupon_price > 20,1,0)),2) AS max_coupons_hx_pro
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  AND REPLACE(SUBSTR(send_time,1,10),'-','') >= '${bizdate_1095}'
  GROUP BY mbr_id
)
,coupons_hx AS (
    SELECT mbr_id
          ,REPLACE(SUBSTR(verifi_time,1,10),'-','') AS verifi_time
          ,TO_CHAR(DATEADD(verifi_time,-30,'dd'),'yyyymmdd') AS verifi_time_st
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  AND is_hx = 'Y'
  AND REPLACE(SUBSTR(send_time,1,10),'-','') >= '${bizdate_1095}'
  --AND mbr_id = 'n-7786489'
)
,u_va_bill_time AS (
    SELECT mbr_id
        ,REPLACE(SUBSTR(busi_date,1,10),'-','') AS busi_date
        ,REPLACE(SUBSTR(last_bill_time,1,10),'-','') AS last_bill_time
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_1095}' 
    AND account_money > 0 
)
,coupons_hx_time AS (
    SELECT coupons_hx.mbr_id
    FROM coupons_hx
    JOIN u_va_bill_time
      ON coupons_hx.mbr_id = u_va_bill_time.mbr_id
     AND coupons_hx.verifi_time_st > u_va_bill_time.last_bill_time --上一次消费时间早于核销三个月
     AND coupons_hx.verifi_time <= u_va_bill_time.busi_date        --本次消费时间大于等于核销时间
    GROUP BY coupons_hx.mbr_id
)
,coupons_lifespan AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= '${bizdate}'
  AND REPLACE(SUBSTR(effective_end_time,1,10),'-','') >= '${bizdate}'
  --AND mbr_id = 'n-7786489'
)
INSERT OVERWRITE TABLE  alg_prd.dwd_mbr_marketing_df PARTITION (ds='${bizdate}')
SELECT  a.mbr_id
       --,a.mbr_mobile  --手机号
       -----用户属性---------
       ,a.is_stu --是否大学生
       ,a.is_emp --是否内部员工
       ,a.is_hkh --是否黑客户
       -----用户价值---------
       ,a.mbr_level_name --会员等级
       ,DATEDIFF (GETDATE(), a.reg_time,'dd') AS reg_time  --会员时长
       ,u_va.bill_count         --历史完单量
       ,ROUND(u_va.account_money) AS account_money          --总消费金额
       ,u_va_3.bill_count_3     --近期完单量
       ,ROUND(u_va_3.account_money_3) AS account_money_3    --近期消费金额
       ,ROUND(IF(DATEDIFF (GETDATE(), a.reg_time,'dd')>='${bizdate_1095}','${bizdate_1095}'
            ,DATEDIFF (GETDATE(), a.reg_time,'dd'))/u_va.bill_count,0) --出单周期
       ,u_va.psd                --消费时间标准差
       ,IF(max_bill_getdate >= ROUND(IF(DATEDIFF (GETDATE(), a.reg_time,'dd')>='${bizdate_1095}','${bizdate_1095}'
            ,DATEDIFF (GETDATE(), a.reg_time,'dd'))/u_va.bill_count,0) + u_va.psd*3,'是','否') AS if_silent      --是否沉默 末次消费至今时间大于出单周期+三倍出单周期
       ,IF(u_va_3_last_mon.last_account_money/avg_money<0.7,'是','否') AS if_lower_price  --末单前是否降客单价
       ,ROUND(u_va.avg_money) AS avg_money                  --平均客单价
       ,ROUND(u_va.max_account_money) AS max_account_money  --最大客单价
       ,u_va.account_money_psd  --客单价标准差
       ,mbr_dish.dish_code      --点过最多的菜品编码
       ,mbr_dish.dish_name      --点过最多的菜品名称
       ,u_va.reduce_money            --总优惠金额
       ,u_va.average_reduce_money    --平均优惠占比
       ,ROUND(u_va_reduce.bill_reduce_money_count/u_va.bill_count,4) AS bill_pre_pro --优惠订单占比
       ,reduce_money_pro             --优惠订单中平均优惠占比
       ,u_va.avg_reduce_money        --平均优惠金额
       ,u_va.max_reduce_money        --最大优惠金额
       -----优惠券---------
       ,coupons.coupons_count        --发券数量
       ,coupons.is_hx                --核销次数
       ,coupons.hx_pro               --券核销比例
       ,coupons.min_coupons          --小券发放数量
       ,coupons.min_coupons_hx       --小券核销数量
       ,coupons.min_coupons_hx_pro   --小券核销比例
       ,coupons.max_coupons          --大券发放数量
       ,coupons.max_coupons_hx       --大券核销数量
       ,coupons.max_coupons_hx_pro   --大券核销比例
       ,IF(coupons_hx_time.mbr_id IS NOT NULL,'是','否') AS if_awaken --是否是券唤醒出单
       ,reduce_money_book_pro        --优惠金额占比(优惠订单)
       ,IF(max_bill_getdate >= ROUND(IF(DATEDIFF (GETDATE(), a.reg_time,'dd')>='${bizdate_1095}','${bizdate_1095}'
            ,DATEDIFF (GETDATE(), a.reg_time,'dd'))/u_va.bill_count,0) + u_va.psd,'是','否') AS if_silent_1      --是否沉默 末次消费至今时间大于出单周期+1倍出单周期标准差
       ,IF(max_bill_getdate >= ROUND(IF(DATEDIFF (GETDATE(), a.reg_time,'dd')>='${bizdate_1095}','${bizdate_1095}'
            ,DATEDIFF (GETDATE(), a.reg_time,'dd'))/u_va.bill_count,0) + u_va.psd,'是','否') AS if_silent_2      --是否沉默 末次消费至今时间大于出单周期+2倍出单周期标准差
       ,IF(coupons_lifespan.mbr_id IS NOT NULL,'有券','无券') AS if_coupons --有无券
       ,u_va_date.bill_count_date  --当天完单量
       ,u_va_date.account_money_date  --当天消费金额
       ,u_va_date.reduce_money_date  --当天优惠金额
FROM    cmdm.dim_mbr_basic AS a
LEFT JOIN u_va
       ON a.mbr_id = u_va.mbr_id
LEFT JOIN u_va_3
       ON a.mbr_id = u_va_3.mbr_id
LEFT JOIN u_va_3_last_mon
       ON a.mbr_id = u_va_3_last_mon.mbr_id
LEFT JOIN mbr_dish
       ON a.mbr_id = mbr_dish.mbr_id
LEFT JOIN u_va_reduce
       ON a.mbr_id = u_va_reduce.mbr_id
LEFT JOIN coupons
       ON a.mbr_id = coupons.mbr_id
LEFT JOIN coupons_hx_time
       ON a.mbr_id = coupons_hx_time.mbr_id
LEFT JOIN coupons_lifespan
       ON a.mbr_id = coupons_lifespan.mbr_id
LEFT JOIN u_va_date
       ON a.mbr_id = u_va_date.mbr_id
       
WHERE a.ds = MAX_PT("cmdm.dim_mbr_basic")
  AND a.mbr_level_code IN ( '4','3','2','1' )
  AND a.mbr_status_code = '0'
  --AND a.mbr_id = 'n-7786489'
;
 


-----------------标签项---------------------------
WITH tb AS (
    SELECT mbr_id
            ,rank() OVER (PARTITION BY mbr_id ORDER BY average_reduce_money DESC) AS average_reduce_money_desc
            ,rank() OVER (PARTITION BY mbr_id ORDER BY bill_pre_pro DESC) AS bill_pre_pro_desc 
        FROM alg_prd.dwd_mbr_marketing_df AS a
        WHERE a.ds = MAX_PT("alg_prd.dwd_mbr_marketing_df")
        AND a.bill_count > 0
)
INSERT OVERWRITE TABLE  alg_prd.dws_mbr_marketing_df PARTITION (ds='${bizdate}')
SELECT a.mbr_id         
      ,mbr_level_name       --会员等级
      ,b.belong_city_name   --归属城市
      ,CASE WHEN a.bill_count = 1 THEN 1
            WHEN a.bill_count = 2 THEN 2
            WHEN a.bill_count >= 3  AND a.bill_count < 5 THEN 3
            WHEN a.bill_count >= 5  AND a.bill_count < 10 THEN 4
            WHEN a.bill_count >= 10 AND a.bill_count < 20 THEN 5
            WHEN a.bill_count >= 20 THEN 6
        ELSE NULL END AS bill_count  --完单量分组 1单	2单	3~5单	5~10单	10~20单	20单及以上
      ,CASE WHEN a.account_money < 200 THEN 1
            WHEN a.account_money >= 200  AND a.account_money < 500 THEN 2
            WHEN a.account_money >= 500  AND a.account_money < 1000 THEN 3
            WHEN a.account_money >= 1000  AND a.account_money < 5000 THEN 4
            WHEN a.account_money >= 5000 AND a.account_money < 10000 THEN 5
            WHEN a.account_money >= 10000 THEN 6
        ELSE NULL END AS account_money  --消费金额 200以内	200~500	500~1000	1000~5000	5000~10000	10000及以上
      ,CASE WHEN a.reg_time < 90 THEN 1
            WHEN a.reg_time >= 90  AND a.reg_time < 180 THEN 2
            WHEN a.reg_time >= 180  AND a.reg_time < 365 THEN 3
            WHEN a.reg_time >= 365  AND a.reg_time < 730 THEN 4
            WHEN a.reg_time >= 730 AND a.reg_time < 1095 THEN 5
            WHEN a.reg_time >= 1095 THEN 6
        ELSE NULL END AS reg_time  --会员时长	3个月以内	3~6个月	6~12个月	1~2年	2~3年	3年及以上
      ,CASE WHEN a.avg_money < 100 THEN 1
            WHEN a.avg_money >= 100  AND a.avg_money < 150 THEN 2
            WHEN a.avg_money >= 150  AND a.avg_money < 200 THEN 3
            WHEN a.avg_money >= 200  AND a.avg_money < 300 THEN 4
            WHEN a.avg_money >= 300 AND a.avg_money < 500 THEN 5
            WHEN a.avg_money >= 500 THEN 6
        ELSE NULL END AS avg_money  --平均单价	100以内	100~150	150~200	200~300	300~500	500及以上
      ,CASE WHEN a.account_money_psd < 100 THEN 1
            WHEN a.account_money_psd >= 100  AND a.account_money_psd < 150 THEN 2
            WHEN a.account_money_psd >= 150  AND a.account_money_psd < 200 THEN 3
            WHEN a.account_money_psd >= 200  AND a.account_money_psd < 300 THEN 4
            WHEN a.account_money_psd >= 300 AND a.account_money_psd < 500 THEN 5
            WHEN a.account_money_psd >= 500 THEN 6
        ELSE NULL END AS account_money_psd  --平均单价标准差	100以内	100~150	150~200	200~300	300~500	500及以上
       ,ROUND((tb.average_reduce_money_desc + tb.bill_pre_pro_desc)/2,2) AS average_pro  --优惠权重
       ,reduce_money_book_pro   --优惠金额占比
FROM alg_prd.dwd_mbr_marketing_df AS a
LEFT JOIN edw_prd.dws_mbr_belong_df AS b 
       ON a.mbr_id = b.mbr_id 
      AND b.ds = MAX_PT('edw_prd.dws_mbr_belong_df')
LEFT JOIN tb
       ON a.mbr_id = tb.mbr_id 
WHERE a.ds = MAX_PT("alg_prd.dwd_mbr_marketing_df")
  AND a.bill_count > 0
;



