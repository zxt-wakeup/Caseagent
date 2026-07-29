
--todo： 
--    1、关联用户的历史优惠订单中的优惠比例，平均优惠金额，然后看一下分布，对应到优惠券分档上
--    2、过滤掉，非企微且有过7天触达的，有券的，30天内出过单的，每一步的过滤还剩下多少人，最终还剩下多少人
--    3、给出来券的种类，最低9折，单均补贴29元以下，总花费58万
--        单价50以上可用
--        9折最高抵扣30元
--        满100减8
--        满100减10
--        满100减15
--        满150减10
--        满150减15
--        满150减20
--        满200减15
--        满200减20
--        满200减25
--        满300减20
--        满300减30
--drop table mbr_user_0611;
--CREATE TABLE mbr_user_0611 AS 
drop table mbr_user_0617;
CREATE TABLE mbr_user_0617 AS 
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
            WHERE ds = '${bizdate}' 
)
,qw AS (SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = '${bizdate}'
        GROUP BY mbr_id
)
,cd AS (SELECT member_id AS mbr_id
              ,DATEDIFF(TO_DATE('${bizdate}' ,'yyyymmdd'),MAX(send_time),'dd') AS cd_dd
         FROM uds.ads_cdp_mbr_message_push_record_df
        WHERE ds = '${bizdate}'
          AND status = 1
        GROUP BY member_id)        
--,yq AS (
--    SELECT mbr_id 
--          ,MAX(if_coupons) AS if_coupons
--            FROM alg_prd.dwd_mbr_marketing_df
--            WHERE ds >= 20240507
--            AND ds <= 20240513
--            --AND if_coupons = '有券'
--            GROUP BY mbr_id
--)      
,yq AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= '${to_day_7}'
  AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= '${to_day}'
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
,jz AS (SELECT mbr_id 
         FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > '${bizdate_30}' 
          AND ds <= '${bizdate}' 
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
    AND reduce_money <= account_money
    GROUP BY mbr_id
)
SELECT  a.mbr_id AS "会员编码"
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS "是否企微用户"
       ,IF(cd.cd_dd <= 7,'是','否') AS "7天内触达"
       --,yq.if_coupons AS "是否有券"
       ,IF(yq.mbr_id IS NOT NULL,'有券','无券') AS "是否有券" --有无券
       ,IF(jz.mbr_id IS NOT NULL,'是','否') AS "近30天是否完单"
       ,cm.silent AS "沉默等级"
       ,cm.mbr_level_name AS "会员等级"
        ,CASE WHEN a.bill_count = 1 THEN '1单'
              WHEN a.bill_count = 2 THEN '2单'
              WHEN a.bill_count = 3 THEN '3~5单'
              WHEN a.bill_count = 4 THEN '5~10单'
              WHEN a.bill_count = 5 THEN '10~20单'
              WHEN a.bill_count = 6 THEN '20单及以上'
            ELSE NULL END 
        AS "完单分组"
        ,CASE WHEN a.average_pro_zb = 1 THEN '前1/3'
              WHEN a.average_pro_zb = 2 THEN '中1/3'
              WHEN a.average_pro_zb = 3 THEN '后1/3'
            ELSE NULL END 
        AS "优惠权重分组"
        ,CASE WHEN a.reg_time = 1 THEN '3个月以内'
              WHEN a.reg_time = 2 THEN '3~6个月'
              WHEN a.reg_time = 3 THEN '6~12个月'
              WHEN a.reg_time = 4 THEN '1~2年'
              WHEN a.reg_time = 5 THEN '2~3年'
              WHEN a.reg_time = 6 THEN '3年及以上'
            ELSE NULL END 
        AS "会员时长分组"
        ,CASE WHEN a.avg_money = 1 THEN '100以内'
              WHEN a.avg_money = 2 THEN '100~150'
              WHEN a.avg_money = 3 THEN '150~200'
              WHEN a.avg_money = 4 THEN '200~300'
              WHEN a.avg_money = 5 THEN '300~500'
              WHEN a.avg_money = 6 THEN '500及以上'
            ELSE NULL END 
        AS "平均单价分组"
       ,cm.avg_reduce_money AS "平均优惠金额"
       ,u_va_reduce.reduce_money_pro AS "优惠订单中平均优惠占比"
FROM alg_prd.dws_mbr_marketing_df AS a 
LEFT JOIN cm
       ON a.mbr_id = cm.mbr_id
LEFT JOIN qw
       ON a.mbr_id = qw.mbr_id
LEFT JOIN cd
       ON a.mbr_id = cd.mbr_id
LEFT JOIN yq
       ON a.mbr_id = yq.mbr_id 
LEFT JOIN jz
       ON a.mbr_id = jz.mbr_id 
LEFT JOIN u_va_reduce
       ON a.mbr_id = u_va_reduce.mbr_id
WHERE a.ds = '${bizdate}'
  AND cm.silent <> '否'                --沉默用户
  AND a.bill_count IN ('4','5','6')   --完单分组5单以上的用户
  AND a.average_pro_zb IN ('1','2')   --优惠敏感度为前中
  AND cm.is_stu IS NULL 
  AND cm.is_emp IS NULL 
  AND cm.is_hkh = 0
;

---合计 2168558
SELECT COUNT(1)
FROM mbr_user_0617;

---企微用户 465716
SELECT COUNT(1)
FROM mbr_user_0617
WHERE 是否企微用户 = '是'
;

---过滤7天内触达 460433
SELECT COUNT(1)
FROM mbr_user_0617
WHERE 是否企微用户 = '是'
  AND 7天内触达 = '否'
;

---无券 400975
SELECT COUNT(1)
FROM mbr_user_0617
WHERE 是否企微用户 = '是'
  AND 7天内触达 = '否'
  AND 是否有券 = '无券'
;

---近30天未下过单 373552
SELECT COUNT(1)
FROM mbr_user_0617
WHERE 是否企微用户 = '是'
  AND 7天内触达 = '否'
  AND 是否有券 = '无券'
  AND 近30天是否完单 = '否'
;

--        9折最高抵扣30元
--        满100减8
--        满100减10
--        满100减15
--        满150减10
--        满150减15
--        满150减20
--        满200减15
--        满200减20
--        满200减25
--        满300减20 
--        满300减30
------明细  是否发券交界点 123457
--drop table uat.mbr_user_new_0611;
--CREATE TABLE uat.mbr_user_new_0611 AS 
drop table uat.mbr_user_new_0617;
CREATE TABLE uat.mbr_user_new_0617 AS 
WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
)
,zz AS (SELECT   会员编码
                ,是否企微用户
                ,7天内触达
                ,是否有券
                ,近30天是否完单
                ,沉默等级
                ,会员等级
                ,完单分组
                ,优惠权重分组
                ,会员时长分组
                ,平均单价分组
                ,平均优惠金额
                ,优惠订单中平均优惠占比
                ,CASE 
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
                FROM mbr_user_0617 AS a 
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                AND 是否有券 = '无券'
                AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
)SELECT 会员编码
       ,是否企微用户
       ,7天内触达
       ,是否有券
       ,近30天是否完单
       ,沉默等级
       ,会员等级
       ,完单分组
       ,优惠权重分组
       ,会员时长分组
       ,平均单价分组
       ,平均优惠金额
       ,优惠订单中平均优惠占比
       ,折扣券
       ,IF(row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,折扣券 ORDER BY 平均优惠金额 DESC) % 10 IN (0,2,3,4,6,7,8),1,0) AS "是否发券"
       ,row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,折扣券 ORDER BY 平均优惠金额 DESC) AS rn
FROM zz

;


 

SELECT 是否发券,COUNT(1)
FROM uat.mbr_user_new_0617
GROUP BY 是否发券
--CREATE TABLE IF NOT EXISTS volce_cdp.ads_mbr_user_algo_new_di(
--	mbr_id STRING COMMENT '会员编码',
--	coupon_type STRING COMMENT '券分类' ) 
--PARTITIONED BY (ds STRING) 
--STORED AS ALIORC  
--TBLPROPERTIES ('comment'='算法人群推送') ;

INSERT OVERWRITE TABLE volce_cdp.ads_mbr_user_algo_new_di PARTITION (ds = '${bizdate}')
SELECT 会员编码
      ,折扣券
FROM uat.mbr_user_new_0617
WHERE 是否发券 = '1'
;

----对照组
create table uat.mbr_user_new_0617_dz AS 
SELECT 会员编码
      ,折扣券
FROM uat.mbr_user_new_0617
WHERE 是否发券 = '0'
;


SELECT *
FROM udi.ods_cdp_profile_map_tags_df
WHERE ds = MAX_PT('udi.ods_cdp_profile_map_tags_df')
LIMIT 100
;

SELECT message_type,COUNT(distinct member_id)
FROM uds.ads_cdp_mbr_message_push_record_df
WHERE ds = MAX_PT('uds.ads_cdp_mbr_message_push_record_df')
GROUP BY message_type

SELECT *
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
LIMIT 100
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
),u_va AS (
    SELECT mbr_id 
        ,DATEDIFF (TO_DATE('20240617' ,'yyyymmdd'), MAX(bill_time),'dd') AS max_bill_getdate 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20230501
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
--,wm AS (
    SELECT a.mbr_id,a.mbr_level_name
       ,IF(qw.mbr_id IS NOT NULL,'是','否') AS is_qw
       ,tt.*
    FROM alg_prd.dws_mbr_marketing_df AS a 
    LEFT JOIN cm
        ON a.mbr_id = cm.mbr_id
    LEFT JOIN qw  --限制企微用户
      ON a.mbr_id = qw.mbr_id
    JOIN u_va_date_xz  --最近一次消费时间≥37天
      ON a.mbr_id = u_va_date_xz.mbr_id 
    LEFT JOIN alg_prd.dwd_mbr_marketing_df AS tt 
    ON a.mbr_id = tt.mbr_id
    AND tt.bill_count_date > 0
    AND tt.ds >= 20240617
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
    AND mbr_id LIKE '%-%'
    GROUP BY ds,mbr_id
)
SELECT a.mbr_level_name,is_qw,
COUNT(DISTINCT a.mbr_id) AS "会员数量" 
      ,SUM(b.bill_count_date) AS "完单量"
      ,SUM(b.account_money_date) AS "实收消费金额" 
      ,SUM(b.reduce_money_date) AS "优惠金额" 
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM wm AS a 
JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.mbr_id = c.mbr_id
      AND b.ds = c.ds 
GROUP BY a.mbr_level_name,is_qw
;

SELECT *
FROM alg_prd.dws_mbr_marketing_df
WHERE ds >= 20240617
  AND mbr_id = '1-18193808527'


SELECT ds,mbr_id
        ,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money ) AS reduce_money_date   --当天优惠金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额
        --,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
  AND mbr_id = '1-18193808527'
    GROUP BY ds,mbr_id