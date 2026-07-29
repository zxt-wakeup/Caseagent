--@exclude_input=volce_cdp.ads_cdp_qiwei_account_relation_df
--@exclude_input=alg_prd_dev.hzy_mbr_user_new_0815aa
--@exclude_input=volce_cdp.ads_algo_mbr_coupon_type_new_df
--@exclude_input=uds.ads_cdp_segmentations_detail_di
DROP TABLE alg_prd_dev.hzy_mbr_user_new_0815aa;
create TABLE alg_prd_dev.hzy_mbr_user_new_0815aa as 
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
         FROM uds.ads_cdp_mbr_message_push_record_df -- 9点
        WHERE ds = '${bizdate}'
          AND status = 1
        GROUP BY member_id)        

-- 某个时间内是否有券
,yq AS (
    SELECT mbr_id    
FROM edw_prd.dwd_mbr_new_coupon_record_df -- 9点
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
         FROM edw_prd.dws_mbr_pos_bill_di -- 更新完毕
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
),

linshi1 as (SELECT  a.mbr_id AS "会员编码"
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
  AND cm.is_hkh = 0),
pc AS (
    SELECT member_id
FROM volce_cdp.ads_cdp_qiwei_account_relation_df
WHERE ds = MAX_PT('volce_cdp.ads_cdp_qiwei_account_relation_df')
),
-- SELECT * from linshi1;

----- 去除业务人群包
 table1 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005400','1005405','1005410','1005415') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid)

SELECT   会员编码 as mbr_id
                ,是否企微用户 as is_qw
                ,7天内触达  as reach_seven
                ,是否有券 as have_coupon
                ,近30天是否完单 as spend_30
                ,沉默等级 as silent_level
                ,会员等级 as mbr_level
                ,完单分组 as spend_group
                ,优惠权重分组 as discount_weight
                ,会员时长分组 as mbr_live_group
                ,平均单价分组 as avg_price_group
                ,平均优惠金额 as avg_discount_price
                ,优惠订单中平均优惠占比 as avg_discount_rate
                -- ,CASE 
                --     WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 8 THEN '(算法)满100减8'
                --     WHEN 平均单价分组 = '100~150' AND 平均优惠金额 <= 10 THEN '(算法)满100减10'
                --     WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 10 THEN '(算法)满150减10'
                --     WHEN 平均单价分组 = '150~200' AND 平均优惠金额 <= 15 THEN '(算法)满150减15'
                --     WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 10 THEN '(算法)满200减10'
                --     WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 15 THEN '(算法)满200减15'
                --     WHEN 平均单价分组 = '200~300' AND 平均优惠金额 <= 20 THEN '(算法)满200减20'
                --     WHEN 平均单价分组 = '200~300' AND 平均优惠金额 >  20 THEN '(算法)9折最高抵扣30元'
                --     WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 20 THEN '(算法)满300减20'
                --     WHEN 平均单价分组 IN ('300~500') AND 平均优惠金额 <= 30 THEN '(算法)满300减30'
                --     ELSE '(算法)9折最高抵扣30元' END AS "折扣券"
                ,"(算法)9折最高抵扣30元" AS "coupon"  
                FROM linshi1 AS a
                WHERE 是否企微用户 = '是'
                AND 7天内触达 = '否'
                AND 是否有券 = '无券'
                AND 近30天是否完单 = '否'
                AND EXISTS(SELECT 1 FROM pc WHERE pc.member_id = a.会员编码)  --限制私域用户
                and not EXISTS (SELECT 1 from table1 b where a.会员编码 = b.mbr_id)--- -去除业务重复人群
                and not EXISTS (SELECT 1 from alg_prd_dev.ads_algo_mbr_coupon_onestder_di b where a.会员编码 = b.mbr_id and b.ds=20240816) --- -去除方向一的重复人群（注意814触达失败所815开始）
                and not EXISTS (SELECT 1 from volce_cdp.ads_algo_mbr_coupon_type_new_df b where a.会员编码 = b.mbr_id and b.ds=20240814); --- -去除方向二人群

                -- and ---- 不在历史分区中;

select count(1) from alg_prd_dev.hzy_mbr_user_new_0815aa;

SELECT is_send_coupon,COUNT(is_send_coupon) from (
SELECT   mbr_id,
  coupon,
 '是' as  is_send_coupon
FROM alg_prd_dev.hzy_mbr_user_new_0815aa
UNION ALL 
SELECT   mbr_id,
  coupon,
 '否' as  is_send_coupon
FROM alg_prd_dev.ads_algo_mbr_coupon_onestder_di b 
WHERE b.ds = 20240816 and b.ds>=20240815 -- 取最大分区的数据 因为是全量表，所以包含历史的所有数据,需要限制ds大于0815。
and not EXISTS (SELECT 1 from  alg_prd_dev.hzy_mbr_user_new_0815aa c where b.mbr_id = c.mbr_id)) GROUP BY is_send_coupon; 
--


-- 
select COUNT(1) from alg_prd_dev.ads_algo_mbr_coupon_onestder_di  a where a.ds=20240817 
and  not EXISTS (SELECT 1 from alg_prd_dev.ads_algo_mbr_coupon_onestder_di b where b.ds=20240818 and a.mbr_id = b.mbr_id);
-- ALTER TABLE ads_algo_mbr_coupon_onestder_di ADD COLUMNS (is_send_coupon STRING);
------- 插入
-- alter table alg_prd_dev.ads_algo_mbr_coupon_onestder_di  drop if exists partition(ds = '${bizdate}');
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_mbr_coupon_onestder_di PARTITION (ds = '${bizdate}')
SELECT *from (
SELECT   mbr_id,
  coupon,
 '是' as  is_send_coupon
FROM alg_prd_dev.hzy_mbr_user_new_0815aa
UNION ALL 
SELECT   mbr_id,
  coupon,
 '否' as  is_send_coupon
FROM alg_prd_dev.ads_algo_mbr_coupon_onestder_di b 
WHERE b.ds = 20240816 and b.ds>=20240815 -- 取最大分区的数据 因为是全量表，所以包含历史的所有数据,需要限制ds大于0815。
 and not EXISTS (SELECT 1 from  alg_prd_dev.hzy_mbr_user_new_0815aa c where b.mbr_id = c.mbr_id)); -- 保险下，数据不能跟今天刚取的有重复

-- 检查下
SELECT is_send_coupon,COUNT(is_send_coupon) 
from alg_prd_dev.ads_algo_mbr_coupon_onestder_di 
where ds=MAX_PT("alg_prd_dev.ads_algo_mbr_coupon_onestder_di")
GROUP BY is_send_coupon;

-- ----------  好了，现在插入到cdp 的表里
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_onestd_di PARTITION (ds = '${bizdate}')
SELECT mbr_id
      ,coupon
      ,is_send_coupon
FROM alg_prd_dev.ads_algo_mbr_coupon_onestder_di
where ds = '${bizdate}';



select is_send_coupon,COUNT(is_send_coupon) from volce_cdp.ads_algo_mbr_coupon_type_onestd_di where ds= 20240817 GROUP BY is_send_coupon;
-- SELECT DISTINCT coupon_type from volce_cdp.ads_algo_mbr_coupon_type_onestd_di where ds =20240815;


--------------- 建表
-- drop table if EXISTS alg_prd_dev.ads_algo_mbr_coupon_onestder_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_mbr_coupon_onestder_di(
-- 	mbr_id STRING,
-- 	 coupon STRING,
--      is_send_coupon STRING) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='流程画布-全九折券-每日的分区表为当日口径圈选的人群，不提剔除历史添加的');


-- ---- 手动插入 0814中
-- INSERT INTO alg_prd_dev.ads_algo_mbr_coupon_onestder_di PARTITION (ds = '20240814')
-- select 会员编码 as mbr_id
--                  ,最终折扣券 as coupon,
--                  '是' as is_send_coupon 
--          FROM alg_prd_dev.hzy_mbr_user_new_end_0815
-- where 实验对照 = 0;


create table hzy_date_imformation as 
select date_time,solar_term_name,holiday_type,other_holiday_type from cmdm.dim_date_ya;