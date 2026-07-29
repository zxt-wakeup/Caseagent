SELECT * from edw_prd.dwd_mbr_new_coupon_record_df where ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df");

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
drop table if EXISTS  hzy_mbr_user_0806;
CREATE TABLE hzy_mbr_user_0806 AS 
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

-- 某个时间内是否有券
,yq AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND REPLACE(SUBSTR(effective_start_time,1,10),'-','') <= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd'),1,10),'-','') -- 加7  bizdate 为昨天
  AND REPLACE(SUBSTR(IF(is_hx = 'Y',verifi_time,effective_end_time),1,10),'-','') >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),1,10),'-','')-- 今天
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)

-- 近30天的账单信息
,jz AS (SELECT mbr_id   
         FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),1,10),'-','')  -- -30
          AND ds <= '${bizdate}'  -- 昨天
        GROUP BY mbr_id
)
-- 订单优惠情况
,u_va_reduce AS (
    SELECT mbr_id
        ,COUNT(1) AS bill_reduce_money_count  --优惠订单数量
        ,ROUND(SUM(reduce_money)/SUM(account_money),4) AS reduce_money_pro  
        ,ROUND(SUM(reduce_money)/COUNT(1),4) AS reduce_money_book_pro      
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1095,'dd'),1,10),'-','')  -- -1095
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

-- ---合计 1939917
-- SELECT count(1)
-- FROM mbr_user_0806;

-- ---企微用户 456645
-- SELECT COUNT(1)
-- FROM mbr_user_0806
-- WHERE 是否企微用户 = '是'
-- ;

-- ---过滤7天内触达 253522
-- SELECT COUNT(1)
-- FROM mbr_user_0806
-- WHERE 是否企微用户 = '是'
--   AND 7天内触达 = '否'
-- ;

-- ---无券 248717
-- SELECT COUNT(1)
-- FROM mbr_user_0806
-- WHERE 是否企微用户 = '是'
--   AND 7天内触达 = '否'
--   AND 是否有券 = '无券'
-- ;

-- SELECT count(1) from uat.mbr_user_new_0617; -- 249700
-- ---近30天未下过单 247141
-- SELECT COUNT(1)
-- FROM mbr_user_0806
-- WHERE 是否企微用户 = '是'
--   AND 7天内触达 = '否'
--   AND 是否有券 = '无券'
--   AND 近30天是否完单 = '否'
-- ;

---近30天未下过单 247141 限制私域用户 16w  重合
SELECT COUNT(1)
FROM hzy_mbr_user_0806 a
WHERE 是否企微用户 = '是'
  AND 7天内触达 = '否'
  AND 是否有券 = '无券'
  AND 近30天是否完单 = '否'
    AND EXISTS(SELECT 1 FROM (SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df') ) pc  WHERE pc.member_id = a.会员编码)
and EXISTS (select 1 from uat.mbr_user_new_0617 b where a.会员编码 = b.会员编码)
  --限制私域用户
;


-- -- 关联一下 mbr_user_0617 - 10w的样本量
-- select count(1) from mbr_user_new_0806 a where EXISTS (select 1 from uat.mbr_user_new_0617 b where a.会员编码 = b.会员编码) and  是否企微用户 = '是'
--   AND 7天内触达 = '否'
--   AND 是否有券 = '无券'
--   AND 近30天是否完单 = '否';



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
-- drop table mbr_user_new_0806;




-- hzy_mbr_user_new_0806
-- 
SELECT * from uat.mbr_user_new_0617;

drop table hzy_mbr_user_new_0806;
create TABLE hzy_mbr_user_new_0806 as 
WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
),
linshi1 as (
    select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
  TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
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
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN '(算法)9折最高抵扣30元'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 20 THEN '(算法)满300减20'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN '(算法)满300减30'
                    ELSE '(算法)9折最高抵扣30元' END AS "折扣券"
                ,CASE 
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 8 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 10 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 10 THEN '(算法)满150减15'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 15 THEN '(算法)满150减15'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 10 THEN '(算法)满200减20'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 15 THEN '(算法)满200减20'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 20 THEN '(算法)满200减20'
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN '(算法)9折最高抵扣30元'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 20 THEN '(算法)满300减30'
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN '(算法)满300减30'
                    ELSE '(算法)9折最高抵扣30元' END AS "折扣券二"

                FROM hzy_mbr_user_0806 AS a 
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                AND 是否有券 = '无券'
                AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
)SELECT a.会员编码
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
       ,a.折扣券
       ,折扣券二
       ,IF(row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,a.折扣券 ORDER BY 平均优惠金额 DESC) % 10 IN (0,2,3,4,6),1,0) AS "实验对照"
       ,row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,a.折扣券 ORDER BY 平均优惠金额 DESC) AS rn
        ,if(b.会员编码 is not null ,1,0) as 是否在一期用户中,b.折扣券 as 一期券类型,c.is_hx,c.benefit_name,c.coupon_code 
FROM zz a left JOIN (select 会员编码,折扣券,是否发券 from uat.mbr_user_new_0617) b on a.会员编码=b.会员编码
LEFT JOIN linshi1 C on a.会员编码 = c.mbr_id;
;

SELECT count(1) from hzy_mbr_user_new_0806; 


drop table hzy_mbr_user_new_end_0806;
CREATE  table hzy_mbr_user_new_end_0806 as 
with table1 as (  
    SELECT *, 折扣券二 as 最终折扣券 ,1 as 类型 from hzy_mbr_user_new_0806 WHERE  实验对照=1 and 是否在一期用户中=0 -- 不在一期的用户里，直接赋予更大券额度字段
),
table2 as (
    SELECT *,case 
                    when benefit_name = '社群-10元代金券（满100元可用）' then '(算法)9折最高抵扣30元' 
                    when benefit_name = '社群-10元代金券（满150元可用）' then '(算法)满150减15' 
                    when benefit_name = '社群-10元代金券（满200元可用）' then '(算法)满200减15' 
                    when benefit_name = '社群-15元代金券（满150元可用）' then '(算法)9折最高抵扣30元' 
                    when benefit_name = '社群-15元代金券（满200元可用）' then '(算法)满200减20'
                    when benefit_name = '社群-20元代金券（满200元可用）' then '(算法)9折最高抵扣30元' 
                    when benefit_name = '社群-20元代金券（满300元可用）' then '(算法)满300减30'
                    when benefit_name = '社群-25元代金券（满200元可用）' then '(算法)9折最高抵扣30元' 
                    when benefit_name = '社群-30元代金券（满300元可用）' then '(算法)9折最高抵扣30元' 
                    when benefit_name = '社群-8元代金券（满100元可用）' then '(算法)满100减10' 
                    when benefit_name = '社群-9折优惠券（最高减30元）' then '(算法)89折最高抵扣30元(200起用)' 
                    ELSE '(算法)9折最高抵扣30元' END AS "最终折扣券",
                    2 as 类型
     from hzy_mbr_user_new_0806 WHERE  实验对照=1 and 是否在一期用户中=1 and is_hx is not NULL  --  重合领券人群
),
table3 as (
    SELECT *，case 
                    when 一期券类型 = '(算法)9折最高抵扣30元' then '(算法)9折最高抵扣30元' 
                    when 一期券类型 = '(算法)满100减10' then '(算法)9折最高抵扣15元' 
                    when 一期券类型 = '(算法)满100减8' then '(算法)满100减10' 
                    when 一期券类型 = '(算法)满150减10' then '(算法)满150减15' 
                    when 一期券类型 = '(算法)满150减15' then '(算法)9折最高抵扣20元' 
                    when 一期券类型 = '(算法)满200减10' then '(算法)满200减15' 
                    when 一期券类型 = '(算法)满200减15' then '(算法)满200减20' 
                    when 一期券类型 = '(算法)满200减20' then '(算法)9折最高抵扣25元' 
                    when 一期券类型 = '(算法)满200减25' then '(算法)9折最高抵扣30元' -- 折扣低了 
                    when 一期券类型 = '(算法)满300减20' then '(算法)满300减30' 
                    when 一期券类型 = '(算法)满300减30' then '(算法)9折最高抵扣30元' 
                    ELSE '(算法)9折最高抵扣30元' END AS "最终折扣券",
                    3 as 类型
from hzy_mbr_user_new_0806 WHERE  实验对照=1 and 是否在一期用户中=1 and is_hx is  NULL  --  重合未领券人群
),
table4 as (
    SELECT *,折扣券 as "最终折扣券" ,4 as 类型 from hzy_mbr_user_new_0806 WHERE  实验对照=0  
)
SELECT * from (
    SELECT * from table1 
    UNION ALL 
        SELECT * from table2
    UNION ALL 
        SELECT * from table3 
    UNION ALL 
        SELECT * from table4 
);

SELECT 最终折扣券,count(最终折扣券) from hzy_mbr_user_new_end_0806 GROUP BY 最终折扣券;


SELECT * from hzy_mbr_user_0806;
SELECT * from hzy_mbr_user_new_0806 WHERE  实验对照=1 and 是否在一期用户中=1 and is_hx is not NULL;
SELECT DISTINCT benefit_name from hzy_mbr_user_new_0806 WHERE  实验对照=1 and 是否在一期用户中=1 and is_hx is not NULL;













SELECT * from edw_prd.dwd_mbr_new_coupon_record_df where ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df");

select DISTINCT ds from hzy_sales_predict_240802;

select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
  TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df");


--- 关联上各个字段看看
drop table hzy_mbr_user_new_0806;
create TABLE hzy_mbr_user_new_0806 as 
with linshi1 as (
    select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
  TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
)
SELECT a.* ,if(b.会员编码 is not null ,1,0) as 是否在一期用户中,b.折扣券 as 一期券类型,c.is_hx,c.benefit_name,c.coupon_code  from mbr_user_new_0806 a left JOIN uat.mbr_user_new_0617 b on a.会员编码=b.会员编码
LEFT JOIN linshi1 C on a.会员编码 = c.mbr_id;


-- 看下一期中发券了，未领取的情况。
SELECT 一期券类型,count(一期券类型) from hzy_mbr_user_new_0806 where 是否在一期用户中=1 and is_hx is null  GROUP BY 一期券类型;

SELECT * from edw_prd.dwd_mbr_new_coupon_record_df a 
where ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and EXISTS (SELECT 1 from hzy_mbr_user_new_0806 b where a.mbr_id = b.会员编码 );



--- 一期每个券的核销率
SELECT benefit_name,sum(if(is_hx='Y',1,0))/count(is_hx) from (
select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
  TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")) GROUP BY benefit_name ORDER BY benefit_name;

 --- 发放核销率
-- SELECT 折扣券,sum(if(is_hx='Y',1,0))/count(is_hx)  from (
-- select b.*,a.is_hx from uat.mbr_user_new_0617 b  LEFT JOIN ( select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
--   TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
--  AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")) a on a.mbr_id=b.会员编码) GROUP BY 折扣券;
 --- 发放核销率
SELECT 折扣券,sum(if(is_hx='Y',1,0))/count(会员编码)  from (
select b.*,a.is_hx from uat.mbr_user_new_0617 b  LEFT JOIN ( select mbr_id,is_hx,benefit_name ,coupon_code from edw_prd.dwd_mbr_new_coupon_record_df where  
  TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20240617'
 AND remark LIKE '%算法%' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")) a on a.mbr_id=b.会员编码) GROUP BY 折扣券;
 

 -- 选择不在一期的用户中进行分析 
 -- 关联到券表 
 -- 多少用户曾经收到过券 134772
-- select count(DISTINCT mbr_id) from edw_prd.dwd_mbr_new_coupon_record_df a where  
--   TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and EXISTS (SELECT 1 from 
--   hzy_mbr_user_new_0806 b where a.mbr_id = b.会员编码 and b.是否在一期用户中 = 0);

-- 看下个数
select is_hx,count(mbr_id)  from edw_prd.dwd_mbr_new_coupon_record_df a where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and EXISTS (SELECT 1 from 
hzy_mbr_user_new_0806 b where a.mbr_id = b.会员编码 and b.是否在一期用户中 = 0) AND (template_type='满减券' or template_type='折扣券') and channel='人群投放' GROUP BY is_hx;

-- 看下每个benefit_name的核销率
select benefit_name,sum(if(is_hx='Y',1,0))/count(benefit_name),count(benefit_name) from edw_prd.dwd_mbr_new_coupon_record_df a where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and EXISTS (SELECT 1 from 
hzy_mbr_user_new_0806 b where a.mbr_id = b.会员编码 and b.是否在一期用户中 = 0) AND (template_type='满减券' or template_type='折扣券') and channel='人群投放' GROUP BY benefit_name;


-- 统计好了 开始关联
-- 
 select a.*,b.最小核销金额,c.最大发放金额  from hzy_mbr_user_new_0806 a left JOIN (select mbr_id,min(coupon_price) as 最小核销金额 from edw_prd.dwd_mbr_new_coupon_record_df  where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and (template_type='满减券' or template_type='折扣券') and channel='人群投放' 
and is_hx='Y' GROUP BY mbr_id) b  on a.会员编码 = b.mbr_id
left JOIN (select mbr_id,MAX(coupon_price) as 最大发放金额 from edw_prd.dwd_mbr_new_coupon_record_df  where  
TO_CHAR(DATEADD(send_time,-8,'HH'),'yyyymmdd') >= '20220801' and ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df") and (template_type='满减券' or template_type='折扣券') and channel='人群投放' 
and is_hx='N' GROUP BY mbr_id) c on a.会员编码 = c.mbr_id
 where a.是否在一期用户中 = 0;





 

 SELECT * from edw_prd.dwd_mbr_new_coupon_record_df  where ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df");




SELECT a.id, b.mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004392') and ds > 20240604
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    -- 表示全量表，但这里使用的是ds>0
    WHERE ds > 0
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid;



select * 
from uds.ads_cdp_segmentations_detail_di 
where ds >'20240501'
AND id='1004435';


SELECT cdp_id
        ,cdp_name
        ,total_counts
        ,update_time
        ,data
FROM udi_dev.manual_cdp_update_flag
WHERE ds = MAX_PT('udi_dev.manual_cdp_update_flag');
