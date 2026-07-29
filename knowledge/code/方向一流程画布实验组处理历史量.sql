
DROP TABLE IF EXISTS alg_prd_dev.hzy_mbr_user_1128;
CREATE TABLE alg_prd_dev.hzy_mbr_user_1128 AS 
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
        WHERE ds = MAX_PT('cmdm.dim_mbr_private_basic')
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



select COUNT(1) from alg_prd_dev.hzy_mbr_user_1128;


-- 正式的券
DROP TABLE IF EXISTS alg_prd_dev.hzy_mbr_user_new_1128;
create TABLE alg_prd_dev.hzy_mbr_user_new_1128 as 
WITH pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
),
----- 一期的发券情况
linshi1 as (
SELECT mbr_id,coupon_type,if(is_hx is not null,1,0) as get_coupon,if(is_hx='Y',1,0) as is_hx,'1' as type1 from(
select a.*, b.benefit_name AS 领取的券
        ,b.remark
        ,b.is_hx
        ,b.verifi_time
        ,b.check_code
         from volce_cdp.ads_algo_mbr_coupon_type_onestd_di a 
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905
                AND     remark LIKE "%私域-8月算法%"
            ) b
ON      a.mbr_id = b.mbr_id 
where a.ds = 20240828)
union all
SELECT
  a.mbr_id,
  a.coupon_type,if(is_hx is not null,1,0) as get_coupon,if(is_hx='Y',1,0) as is_hx,'2' as type1
FROM volce_cdp.ads_algo_mbr_coupon_type_new_df a 
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905
                AND     remark LIKE "%私域-8月算法%"
            ) b
ON      a.mbr_id = b.mbr_id 
 WHERE a.ds = '20240901'
)
----- 去除业务人群包
--  table1 as (
-- SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
-- FROM (
--     SELECT id, mbr_id,ds
--     FROM uds.ads_cdp_segmentations_detail_di 
--     WHERE id IN ('1005400','1005405','1005410','1005415') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
-- ) a
-- LEFT JOIN (
--     SELECT mbr_id, unionid
--     FROM cmdm.dim_mbr_private_basic
--     WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--     GROUP BY mbr_id, unionid
-- ) b ON a.mbr_id = b.unionid)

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
                ,b.uplift
                ,b.t1_value
                ,b.coupon_type_name
                FROM alg_prd_dev.hzy_mbr_user_1128 AS a 
                left JOIN (select * from alg_prd.dwd_mbr_marketing_model_result_uplift where ds = MAX_PT('alg_prd.dwd_mbr_marketing_model_result_uplift')) b
                on  a.会员编码 = b.mbr_id
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                AND 是否有券 = '无券'
                AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
                -- and not EXISTS (SELECT 1 from table1 b where a.会员编码 = b.mbr_id) --- -去除业务重复人群
                and not EXISTS (select 1 from alg_prd.hzy_mbr_user_new_end_contrast c where a.会员编码 = c.mbr_id and c.ds>0) -- 剔除历史对照组
                and  EXISTS (select 1 from alg_prd.hzy_mbr_user_new_end_experiment d where a.会员编码 = d.mbr_id and d.ds>0) -- 只存在在历史的实验组里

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
       ,uplift
       ,t1_value
       ,coupon_type_name
       ,IF(row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,a.折扣券 ORDER BY 平均优惠金额 DESC) % 10 IN (0,2,3,4,6),1,0) AS "实验对照老版本"
        ,row_number() OVER (ORDER BY uplift DESC) as uplift_rank
        ,IF(ntile(2) OVER (ORDER BY uplift DESC) = 1, 1, 0) AS "实验对照"
       ,row_number() OVER (PARTITION BY 沉默等级,会员等级,完单分组,优惠权重分组,会员时长分组
                        ,平均单价分组,a.折扣券 ORDER BY 平均优惠金额 DESC) AS rn
        ,if(b.mbr_id is not null ,1,0) as 是否在一期用户中,b.coupon_type as 一期券类型,is_hx
FROM zz a left JOIN (select mbr_id,coupon_type,is_hx from linshi1) b on a.会员编码=b.mbr_id
;

select COUNT(1) from alg_prd_dev.hzy_mbr_user_new_1128;
select * from alg_prd_dev.hzy_mbr_user_new_1128;
select 实验对照,AVG(uplift),avg(t1_value) from alg_prd_dev.hzy_mbr_user_new_1128 GROUP BY 实验对照;


-- SELECT 是否在一期用户中,COUNT(1) from alg_prd_dev.hzy_mbr_user_new_1128 GROUP BY 是否在一期用户中;
-- 最终券  alg_prd_dev.hzy_mbr_user_new_end_1128 长期使用不可删除 
DROP TABLE IF EXISTS alg_prd_dev.hzy_mbr_user_new_end_1128;
CREATE  table alg_prd_dev.hzy_mbr_user_new_end_1128 as 
with table3 as (
    SELECT *,CASE 
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 8 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 10 THEN '(算法)满100减10'
                    WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 15 THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣15元','(算法)满150减15')  
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 20 THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣20元','(算法)满200减20') 
                    WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣30元',if(coupon_type_name='菜品折扣券','(算法)菜品88折最高抵扣30元（120起用)','(算法)9折最高抵扣30元'))
                    WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣30元',if(coupon_type_name='菜品折扣券','(算法)菜品88折最高抵扣30元（120起用)','(算法)满300减30'))
                    when coupon_type_name = '菜品折扣券' and 优惠订单中平均优惠占比 <0.1 and 平均优惠金额<30 then '(算法)菜品88折最高抵扣30元（120起用)'
                    when coupon_type_name = '菜品折扣券' and 优惠订单中平均优惠占比 <0.1 and 平均优惠金额>=30 then '(算法)菜品88折最高抵扣35元（120起用)'
                    when coupon_type_name = '菜品折扣券' and 优惠订单中平均优惠占比 >=0.1 and 平均优惠金额<30 then '(算法)菜品85折最高抵扣30元（120起用)'
                    when coupon_type_name = '菜品折扣券' and 优惠订单中平均优惠占比 >=0.1 and 平均优惠金额>=30 then '(算法)菜品85折最高抵扣35元（120起用)'
                    ELSE '(算法)9折最高抵扣30元' END  as "最终折扣券" ,
            3 as 类型 
from alg_prd_dev.hzy_mbr_user_new_1128 WHERE  是否在一期用户中=0 -- 不在一期的用户里面
),
table4 as (
    SELECT *,case 
                WHEN 一期券类型 = '(算法)89折最高抵扣30元(120起用)' THEN '(算法)菜品88折最高抵扣35元（120起用)'
                WHEN 一期券类型 = '(算法)9折最高抵扣15元' THEN '(算法)9折最高抵扣20元'
                WHEN 一期券类型 = '(算法)9折最高抵扣20元' THEN '(算法)9折最高抵扣25元'
                WHEN 一期券类型 = '(算法)9折最高抵扣25元' THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣30元',if(coupon_type_name='菜品折扣券','(算法)菜品88折最高抵扣30元（120起用)','(算法)9折最高抵扣30元'))
                WHEN 一期券类型 = '(算法)9折最高抵扣30元' THEN if(coupon_type_name = '全单折扣券','(算法)菜品88折最高抵扣35元（120起用)',if(coupon_type_name='菜品折扣券','(算法)菜品85折最高抵扣30元（120起用)','(算法)菜品88折最高抵扣35元（120起用)'))
                WHEN 一期券类型 = '(算法)满100减10' THEN '(算法)9折最高抵扣15元'
                WHEN 一期券类型 = '(算法)满150减15' THEN '(算法)9折最高抵扣20元'
                WHEN 一期券类型 = '(算法)满200减15' THEN '(算法)9折最高抵扣20元'
                WHEN 一期券类型 = '(算法)满200减20' THEN '(算法)9折最高抵扣25元'
                WHEN 一期券类型 = '(算法)满300减30' THEN if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣30元',if(coupon_type_name='菜品折扣券','(算法)菜品88折最高抵扣30元（120起用)','(算法)9折最高抵扣30元'))
                ELSE if(coupon_type_name = '全单折扣券','(算法)9折最高抵扣30元',if(coupon_type_name='菜品折扣券','(算法)菜品88折最高抵扣30元（120起用)','(算法)9折最高抵扣30元'))
                END AS "最终折扣券",
            4 as 类型 
from alg_prd_dev.hzy_mbr_user_new_1128 WHERE  是否在一期用户中=1 -- 不在一期的用户里面
)

SELECT 会员编码 as mbr_id,是否在一期用户中 as is_last_target,最终折扣券 as end_coupon,实验对照 as contrast_or_experiment,uplift,t1_value from ( 
        SELECT * from table3
    UNION ALL 
        SELECT * from table4 
);


select COUNT(1) from alg_prd_dev.hzy_mbr_user_new_end_1128 
where end_coupon  in (SELECT coupon_type from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df where ds = MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df'));

select contrast_or_experiment,COUNT(*) from alg_prd_dev.hzy_mbr_user_new_end_1128 GROUP BY contrast_or_experiment;
select contrast_or_experiment,COUNT(*),AVG(uplift),avg(t1_value) from alg_prd_dev.hzy_mbr_user_new_end_1128 GROUP BY contrast_or_experiment;

select contrast_or_experiment,end_coupon,COUNT(*) from alg_prd_dev.hzy_mbr_user_new_end_1128 GROUP BY contrast_or_experiment,end_coupon;
select end_coupon,COUNT(*) from alg_prd_dev.hzy_mbr_user_new_end_1128 GROUP BY contrast_or_experiment,end_coupon;