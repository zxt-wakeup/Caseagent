--odps sql 
--********************************************************************--
--创建时间:2024-04-28 10:12:40
--创建者:杜娅丽-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


; 表字段解释
; source_code string gaia系统的商品编码 ==物料对应的单位不一样，类似于sku编码
; storage_type 分库类型
; storage_code 分库编码 ==不同类型的货进不同的库
; status 状态:1有效,0无效 ==是否可开货的判断条件之一，要结合其他表的其他条件综合判断
; sap_code sap编码 ==不同表的含义不一样，表的主键概念
; unit_code 单位编码 ==与 source_code 一对一的关系
; business_type 业务类型：ZS/FZS ===区分商品是直送还是仓送
; tag 标签，0默认，1员工餐无效，2员工餐有效 ==区分是门店开货还是员工餐开货


------物料对应的最小起订量信息
select 
            customer_code 
            sap_code AS material_code,
            NVL(min_quantity,0) AS min_quantity,
        from 
alg_prd.src_sealstock_gyl_t_customer_product_rel_hf
where ds = '20240507'
然后customer_code关联udi.ods_supc_gyl_t_base_organization_hh_df的code取出sap_code，
sap_code关联cmdm.dim_pub_store_basic的sap_store_id，就可以取出门店名称了，
其他物料相关的信息alg_prd.src_sealstock_gyl_t_customer_product_rel_hf里都有



-----蜀海可开货
,customer_product AS 
(SELECT 
    customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
GROUP BY 
    customer_code,sap_code
)





------大学生使用优惠券的数据
marketing库 ali_activity_draw_log 表 是记录 支付宝大学生 88折 和 69折领取的记录
select * from ali_activity_draw_log
where id = "80168773";
用下member_label判断大学生

1、pro_coupon_log 表中根据name取6.9折折扣券 或者 88折折扣券  代表这个账单是大学生优惠的 其中pro_coupon_log的table_bill_id 就是 pro_tabel_bill 的主键 。
2、pro_tabel_bill中member_id即是给积分的人的会员id。


关联会员表 获取会员手机号，会员ID
select * from  member_third  where out_id = "2088722762700670"
在member库，out_id 对应 marketing库的ali_activity_draw_log的draw_uuid



dwt_mbr_discount_money_detail_mi_analysis 账单优惠拆分表
https://dmc-cn-beijing.data.aliyun.com/dm/odps-table/odps.cmdm.dim_mbr_basic/ ==会员维度表
https://dmc-cn-beijing.data.aliyun.com/dm/odps-table/odps.edw_prd.dwd_mbr_score_detail_di/detail  ==捞币的明细信息
https://dmc-cn-beijing.data.aliyun.com/dm/odps-table/odps.edw_prd.dws_mbr_score_growth_df/  ===最新截止昨天会员剩余的捞币




------区分扫码支付还是pad支付
dwd_trd_pos_paybill_di
支付宝扫码点餐支付是只有MO_SCAN_aliAppletPay 这一个
ALI_APPLET_PAY（高频）和F2F_ALI_PAY 这两个是IPAD生成支付二维码扫码支付的





---------反作弊相关的sql

--odps sql 
--********************************************************************--
--author:王旭-数据
--create time:2024-04-29 10:23:06
--********************************************************************--
WITH mbr AS (
    SELECT 
        mbr_id,mbr_level_code,mbr_level_name,reg_time,mbr_mobile,reg_channel,mbr_discnt_name
        , ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mobile
    FROM
        cmdm.dim_mbr_basic 
    WHERE ds=${bizdate}
    -- and mbr_status_code=0
--     and  ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mobile in  ('15027850228',
-- '15304398690',
-- '18513227132',
-- '18032552803',
-- '15830770689')

)
, device_mbr AS (
  select
  concat(model,"_",track_signup_original_id) as device_id,login_id as mbr_id
  FROM
  udi.ods_emr_events_di
  WHERE  ds >= ${bizdate60} 
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= ${bizdate60}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id),login_id
),
feature_mbr as
(
select  
b.mbr_id,
mbr_level_name,
case when substr(mbr_mobile,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end 是否异常号段,
sum(pos账单数) 近七天pos账单数,
SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(pos门店集合)),","),""))) as 近七天门店数,
SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(pos城市集合)),","),""))) as 近七天城市数
from  
        (
        SELECT
        key mbr_id,
        feature,
        ds,
        concat_ws('-',substr(ds,1,4),substr(ds,5,2),substr(ds,7,2)) biz_date,
        -- DATEDIFF(TO_DATE('2024-03-01 00:00:00'),to_date(concat_ws('-',substr(ds,1,4),substr(ds,5,2),substr(ds,7,2))),'dd'),
        split(feature,'\\\|')[3]  pos账单数,
        split(feature,'\\\|')[5]  pos账单优惠券金额,
        split(feature,'\\\|')[6]  pos门店集合,
        split(feature,'\\\|')[7]  pos城市集合,
        split(feature,'\\\|')[10]  手机登陆桌台的次数,
        split(feature,'\\\|')[11]  手机登陆桌台的门店集合,
        split(feature,'\\\|')[13]  积分变动次数,
        split(feature,'\\\|')[14]  积分变动总额,
            split(feature,'\\\|')[15]  积分变动门店集合,
            split(feature,'\\\|')[24]  投诉总次数, 
            split(feature,'\\\|')[25]   投诉的门店总数量

        FROM alg_prd.dwd_anticheat_feature_di  a 

        WHERE ds >= replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),-6),'-','')
        and  ds<=${bizdate}
        AND type = 'mbr'
        ) b 
left  JOIN   
(
                        SELECT
                        distinct 
                        mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
                        reg_time,app_pnp_name
                        FROM cmdm.dim_mbr_basic
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
                        -- and  mbr_level_name='黑海'
        ) a 

on a.mbr_id=b.mbr_id
group by  b.mbr_id,mbr_level_name,
case when substr(mbr_mobile,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end
)

,fengjin as
(
                SELECT
                member_id mbr_id

                FROM    udi.src_crm_black_record_df  a--冻结
                inner join   
                        (
                        SELECT
                        distinct 
                        mbr_id,
                        mbr_level_name
                        FROM cmdm.dim_mbr_basic
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
                        -- and  mbr_level_name='黑海'
                        ) b  
                on a.member_id=b.mbr_id
                WHERE   ds = ${bizdate}
                AND code LIKE '%fr%'   --先看系统封禁  好查找对应的特征的时间
                --and code <>'crm_freeze'
                -- and gmt_create>='2024-01-01 00:00:00'
                AND expire_time >= GETDATE()
                GROUP  by  member_id  
        )  
------------------------------------------------------------------------

select 
a.mobile,a.mbr_id,b.device_id,c.mbr_id,d.*,e.*
from
(select  mbr_id , mobile from  mbr 
where    mobile in 
 ('16521229090',
'13177895724',
'13087806179',
'13206472520',
'15298823456',
'17057705438',
'13115869004',
'15139383951',
'13738332959',
'13143513316',
'17601003976'

)
) a  
left join device_mbr  b 
on a.mbr_id=b.mbr_id
left join device_mbr c 
on b.device_id=c.device_id
left join mbr  d 
on c.mbr_id=d.mbr_id
left join  feature_mbr  e 
on c.mbr_id=e.mbr_id
left join fengjin f 
on c.mbr_id=f.mbr_id
where f.mbr_id is null






-- SELECT 
--         mbr_id,mbr_level_code,mbr_level_name,reg_time,mbr_mobile,reg_channel,mbr_discnt_name
--         ,mbr_status_code
--         , ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mobile
-- FROM
--         cmdm.dim_mbr_basic 
-- WHERE ds=${bizdate}
--     -- and mbr_status_code=0
-- and  ENCRYPT_DECRYPT(mbr_mobile,'decrypt')   
-- in  ('15027850228',
-- '15304398690',
-- '18513227132',
-- '18032552803',
-- '15830770689')








set odps.sql.type.system.odps2 = true;



select source_code, sku_code, storage_type, storage_code, min_quantity, status, sap_code, unit_name, unit_code, sku_specs, sku_name_py_full, sku_name_py_short, business_type, tag
from alg_prd.src_sealstock_gyl_t_customer_product_rel_hf
WHERE ds = '20240507' 



SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')



SELECT 
    bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id 
FROM udi.src_ipms_pro_bom_material_df 
WHERE dr = 'N' AND ds = MAX_PT ('udi.src_ipms_pro_bom_material_df') AND bom_material_type IN ('1','2')



SELECT 
    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
    ,priority
    ,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn
FROM 
    udi.src_aidish_pro_bom_stock_consume_df 
WHERE 
    ds = MAX_PT ('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'




=======cdp标签表
select * 
from uds.ads_mbr_cdp_tag_detail_df
where ds = 20240512 limit 10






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





------统计一下分组对应的数据，用户人群，join账单数据，join活动数据



-----火山埋点数据

select login_id,device_id,all_platform,track_signup_original_id,ip,event_name
from udi.ods_emr_events_di
where ds=20240716
limit 10


------反作弊相关的sql
--odps sql 
--********************************************************************--
--author:王旭-数据
--create time:2024-04-29 10:23:06
--********************************************************************--
WITH mbr AS (
    SELECT 
        mbr_id,mbr_level_code,mbr_level_name,reg_time,mbr_mobile,reg_channel,mbr_discnt_name
        , ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mobile
    FROM
        cmdm.dim_mbr_basic 
    WHERE ds=${bizdate}
    -- and mbr_status_code=0
--     and  ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mobile in  ('15027850228',
-- '15304398690',
-- '18513227132',
-- '18032552803',
-- '15830770689')

)
, device_mbr AS (
  select
  concat(model,"_",track_signup_original_id) as device_id,login_id as mbr_id
  FROM
  udi.ods_emr_events_di
  WHERE  ds >= ${bizdate60} 
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= ${bizdate60}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id),login_id
),
feature_mbr as
(
select  
b.mbr_id,
mbr_level_name,
case when substr(mbr_mobile,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end 是否异常号段,
sum(pos账单数) 近七天pos账单数,
SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(pos门店集合)),","),""))) as 近七天门店数,
SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(pos城市集合)),","),""))) as 近七天城市数
from  
        (
        SELECT
        key mbr_id,
        feature,
        ds,
        concat_ws('-',substr(ds,1,4),substr(ds,5,2),substr(ds,7,2)) biz_date,
        -- DATEDIFF(TO_DATE('2024-03-01 00:00:00'),to_date(concat_ws('-',substr(ds,1,4),substr(ds,5,2),substr(ds,7,2))),'dd'),
        split(feature,'\\\|')[3]  pos账单数,
        split(feature,'\\\|')[5]  pos账单优惠券金额,
        split(feature,'\\\|')[6]  pos门店集合,
        split(feature,'\\\|')[7]  pos城市集合,
        split(feature,'\\\|')[10]  手机登陆桌台的次数,
        split(feature,'\\\|')[11]  手机登陆桌台的门店集合,
        split(feature,'\\\|')[13]  积分变动次数,
        split(feature,'\\\|')[14]  积分变动总额,
            split(feature,'\\\|')[15]  积分变动门店集合,
            split(feature,'\\\|')[24]  投诉总次数, 
            split(feature,'\\\|')[25]   投诉的门店总数量

        FROM alg_prd.dwd_anticheat_feature_di  a 

        WHERE ds >= replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),-6),'-','')
        and  ds<=${bizdate}
        AND type = 'mbr'
        ) b 
left  JOIN   
(
                        SELECT
                        distinct 
                        mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
                        reg_time,app_pnp_name
                        FROM cmdm.dim_mbr_basic
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
                        -- and  mbr_level_name='黑海'
        ) a 

on a.mbr_id=b.mbr_id
group by  b.mbr_id,mbr_level_name,
case when substr(mbr_mobile,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end
)

,fengjin as
(
                SELECT
                member_id mbr_id

                FROM    udi.src_crm_black_record_df  a--冻结
                inner join   
                        (
                        SELECT
                        distinct 
                        mbr_id,
                        mbr_level_name
                        FROM cmdm.dim_mbr_basic
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
                        -- and  mbr_level_name='黑海'
                        ) b  
                on a.member_id=b.mbr_id
                WHERE   ds = ${bizdate}
                AND code LIKE '%fr%'   --先看系统封禁  好查找对应的特征的时间
                --and code <>'crm_freeze'
                -- and gmt_create>='2024-01-01 00:00:00'
                AND expire_time >= GETDATE()
                GROUP  by  member_id  
        )  
------------------------------------------------------------------------

select 
a.mobile,a.mbr_id,b.device_id,c.mbr_id,d.*,e.*
from
(select  mbr_id , mobile from  mbr 
where    mobile in 
 ('16521229090',
'13177895724',
'13087806179',
'13206472520',
'15298823456',
'17057705438',
'13115869004',
'15139383951',
'13738332959',
'13143513316',
'17601003976'

)
) a  
left join device_mbr  b 
on a.mbr_id=b.mbr_id
left join device_mbr c 
on b.device_id=c.device_id
left join mbr  d 
on c.mbr_id=d.mbr_id
left join  feature_mbr  e 
on c.mbr_id=e.mbr_id
left join fengjin f 
on c.mbr_id=f.mbr_id
where f.mbr_id is null






-- SELECT 
--         mbr_id,mbr_level_code,mbr_level_name,reg_time,mbr_mobile,reg_channel,mbr_discnt_name
--         ,mbr_status_code
--         , ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mobile
-- FROM
--         cmdm.dim_mbr_basic 
-- WHERE ds=${bizdate}
--     -- and mbr_status_code=0
-- and  ENCRYPT_DECRYPT(mbr_mobile,'decrypt')   
-- in  ('15027850228',
-- '15304398690',
-- '18513227132',
-- '18032552803',
-- '15830770689')


----反作弊特征表
select * from alg_prd.dwd_anticheat_feature_di
where ds = 20240715 
and type = 'mbr'
limit 19;


---反作弊小时策略命中表
select * from alg_prd.dws_anticheat_rule_hi
where ds = 20240715 
limit 19；


----反作弊封禁结果表
select * from  udi.src_crm_black_record_df 
where ds = 20240715 
limit 10;




with heihui as  
 (
     select  
    member_id,
    sum(封禁次数) 封禁次数,
    sum(弹窗次数) 弹窗次数,
    sum(疑似次数) 疑似次数
     from  
      ( SELECT

       member_id,
      sum( case when  code like '%fr%' then 1 else 0 end) 封禁次数 ,
      sum(case when substr(code,1,2)='ht' then 1 else 0 end) 弹窗次数,
      sum(0) 疑似次数

       FROM    udi.src_crm_black_record_df  a
       WHERE   ds = ${bizdate}
       and gmt_create>='2023-05-01 00:00:00'
       group BY member_id


       union  

        select  
       key member_id,
      sum(0) 封禁次数 ,
      sum(0) 弹窗次数,
      sum(1) 疑似次数

        from  alg_prd.dws_anticheat_rule_hi
        where type='mbr' and ds>='20230501' 
        and  execute_code=0
        and ( rule_code not like 'fr%' or rule_code not like 'ht%' or rule_code not like 'cp%')
        group by key
      )a
      group by member_id
 )


 SELECT 
count(distinct  customer_key) 到店基数 ,
count(distinct case when login_terminal=1  then  customer_key end) 手机登陆基数 --,
-- count(distinct case when b.member_id is not null then   customer_key end ) 黑灰产数
-- *
        FROM udi.src_cust_info_collection_di a 
        -- left join  heihui  b 
        -- on a.customer_key=b.member_id
        WHERE ds>=20240622
        AND login_terminal<>1 --1为手机



-----反作弊模型结果表
select * from alg_prd.dws_anticheat_rule_model_di
where ds >= 2024082
and key = 'n-111917272011072'
limit 10;



select * from alg_prd.ads_anticheat_result_di
where ds >= 20240810
and key = 'n-111917272011072'
limit 50;


select * from alg_prd.dws_anticheat_rule_hi
where ds >= 20240810
and key = 'n-111917272011072'
limit 50;


select * from alg_prd.dws_anticheat_rule_di
where ds >= 20240810
and key = 'n-111917272011072'
limit 50;


select * from alg_prd.dwd_anticheat_feature_di
where ds >= 20240810
and key = 'n-111917272011072'
limit 50;


select * from alg_prd.dwd_anticheat_feature_di
where ds >= 20240810
limit 50;