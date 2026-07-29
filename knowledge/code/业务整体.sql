--odps sql 
--********************************************************************--
--创建时间:2024-07-18 17:37:33
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH u_va_date AS (
    SELECT ds,mbr_id,
        COUNT(1) AS bill_count_date  --当天完单量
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
    SELECT  会员编码,是否发券,会员等级
      ,SUM(b.bill_count_date) AS "当天完单量"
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
GROUP BY 是否发券,会员编码,会员等级
),
control_group as( SELECT 会员编码,是否发券,会员等级
      ,SUM(b.bill_count_date) AS "当天完单量"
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
      AND 是否发券 = '0'
where 是否发券='0'
GROUP BY 是否发券,会员编码,会员等级
),
-- 对照组、业务组重合
s1 as (
SELECT mbr_id，mbr_level_name ,'11' as 类型 from business_target_package a where EXISTS (SELECT 1 from control_group b where a.mbr_id=b.会员编码) ),
-- 实验组、业务组重合
s2 as (
SELECT mbr_id，mbr_level_name,'21' as 类型 from business_target_package a where EXISTS (SELECT 1 from exp_imformation b where a.mbr_id=b.会员编码) ),
-- 我们有 他们没有
s3 as (
SELECT 会员编码 as mbr_id ,会员等级 as mbr_level_name,'10' as 类型 ,'对照组' as group_type from control_group a where  not EXISTS (SELECT 1 from business_target_package b where b.mbr_id=a.会员编码) 
union all 
SELECT 会员编码 as mbr_id ,会员等级 as mbr_level_name ,'10' as 类型 ,'实验组' as group_type from exp_imformation a where  not EXISTS (SELECT 1 from business_target_package b where b.mbr_id=a.会员编码)
),
-- 他们有 ，我们没有
s4 as (
SELECT mbr_id，mbr_level_name,'01' as 类型 from business_target_package a where not EXISTS (SELECT 1 from control_group b where a.mbr_id=b.会员编码)
AND not EXISTS (SELECT 1 from exp_imformation b where a.mbr_id=b.会员编码) 
)，
-- 优惠敏感度的表
discount_sensitivity as (SELECT *,RANK() OVER (ORDER BY 优惠敏感度 ASC ) as 优惠敏感度排名 from (
SELECT 
  mbr_id,
  mbr_level_name,
  bill_pre_pro as 优惠订单占比,
  reduce_money_book_pro as 优惠金额占比,
  -- 计算 bill_pre_pro 的排名
  RANK() OVER (ORDER BY bill_pre_pro DESC) as bill_pre_pro_rank,
  -- 计算 reduce_money_book_pro 的排名
  RANK() OVER (ORDER BY reduce_money_book_pro DESC) as reduce_money_book_pro_rank,
  -- 两个排名的和
  RANK() OVER (ORDER BY bill_pre_pro DESC) + RANK() OVER (ORDER BY reduce_money_book_pro DESC) as 优惠敏感度
FROM 
  alg_prd.dwd_mbr_marketing_df 
WHERE 
  ds = 20240616 
  AND bill_count>0)),
-- 计数
-- SELECT 类型,count(mbr_id) from (
--     SELECT mbr_id，类型 from s1 
--     UNION all 
--     SELECT mbr_id,类型 from s2 
--     UNION ALL 
--     SELECT 会员编码 as mbr_id,类型 from s3
--     UNION ALL 
--     SELECT mbr_id,类型 FROM s4
-- ) 
-- GROUP BY 类型
pos_imf as(
SELECT a.mbr_id,a.mbr_level_name,d.bill_cycle,a.group_type,b.优惠敏感度排名,c.bill_count_date as  当天完单量,c.account_money_date  as 当天实收消费金额,
c.reduce_money_date  as 当天优惠金额,  c.coupon_money_date as 当天券优惠金额,c.ds 
from (select * from business_target_package) a 
left join discount_sensitivity b on a.mbr_id=b.mbr_id 
left join u_va_date c on a.mbr_id= c.mbr_id 
left JOIN   alg_prd.dwd_mbr_marketing_df d on a.mbr_id=d.mbr_id and d.ds=20240614),



max_value as (select max(优惠敏感度排名) as max1 from discount_sensitivity)

-- SELECT mbr_id,mbr_level_name,优惠敏感度排名,sum(当天完单量) as 总单量,sum(当天实收消费金额) as 总实收金额,SUM(当天优惠金额) + sum(当天券优惠金额) as 总优惠金额
-- from pos_imf 
-- GROUP BY mbr_id,mbr_level_name,优惠敏感度排名
-- ;


-- ----  下面这个用 不分实验对照
-- select b.下单会员数,a.* from (
-- SELECT '0' as index1 ,ROUND(AVG(优惠敏感度排名)/(select max1 from max_value),2) as 平均优惠敏感度,sum(当天完单量) as 总单量,round(sum(当天实收消费金额),1) as 总实收金额,round(SUM(当天优惠金额) + sum(当天券优惠金额),1) as 总优惠金额,round(sum(当天实收消费金额)/(SUM(当天优惠金额) + sum(当天券优惠金额)),1) as ROI 
-- from pos_imf) a LEFT JOIN (SELECT '0' as index1,count(distinct mbr_id) as 下单会员数 from pos_imf where 当天实收消费金额 is not NULL and 当天实收消费金额>0) b on a.index1=b.index1;

-- 单独计算出单周期
-- select 类型,avg(cast(bill_cycle as int)) as 平均出单周期 from(
-- select  a.*,b.bill_cycle,b.bill_count from (select '一期总体' as 类型,会员编码 as mbr_id,会员等级 as mbr_level_name,'实验组' as group_type from exp_imformation
-- union ALL select '一期总体' as 类型,会员编码 as mbr_id,会员等级 as mbr_level_name,'对照组' as group_type from control_group)   a
-- left JOIN   alg_prd.dwd_mbr_marketing_df  b ON a.mbr_id=b.mbr_id and b.ds= 20240616
-- ) where bill_count>1 GROUP BY 类型
-- ;

-- 单独计算出单周期
select 类型,group_type,avg(cast(bill_cycle as int)) as 平均出单周期 from(
select  a.*,b.bill_cycle,b.bill_count from (select '业务总体' as 类型,mbr_id,mbr_level_name,group_type from pos_imf)   a
left JOIN   alg_prd.dwd_mbr_marketing_df  b ON a.mbr_id=b.mbr_id and b.ds= 20240616
) where bill_count>1 GROUP BY 类型,group_type
;




----  下面这个用 分实验对照
select c.会员总数,b.下单会员数,a.* from (
SELECT group_type ,round(AVG(bill_cycle),1) as 平均出单周期,ROUND(AVG(优惠敏感度排名)/(select max1 from max_value),2) as 平均优惠敏感度,sum(当天完单量) as 总单量,round(sum(当天实收消费金额),1) as 总实收金额,round(SUM(当天优惠金额) + sum(当天券优惠金额),1) as 总优惠金额,round(sum(当天实收消费金额)/(SUM(当天优惠金额) + sum(当天券优惠金额)),1) as ROI 
from pos_imf GROUP BY group_type) a LEFT JOIN (SELECT group_type,count(distinct mbr_id) as 下单会员数 from pos_imf where 当天实收消费金额 is not NULL and 当天实收消费金额>0 GROUP BY group_type) b on a.group_type=b.group_type
 LEFT JOIN (SELECT group_type,count(distinct mbr_id) as 会员总数 from pos_imf GROUP BY group_type) c on a.group_type=c.group_type;



-- SELECT count(distinct mbr_id) from pos_imf where 当天实收消费金额 is not NULL and 当天实收消费金额>0;-- 统计召回数量




-- 分四海
SELECT a.*,b.下单会员数，c.会员总数 from (
SELECT mbr_level_name, ROUND(AVG(优惠敏感度排名)/(select max1 from max_value),2) as 平均优惠敏感度,sum(当天完单量) as 总单量,round(sum(当天实收消费金额),1) as 总实收金额,round(SUM(当天优惠金额) + sum(当天券优惠金额),1) as 总优惠金额,round(sum(当天实收消费金额)/(SUM(当天优惠金额) + sum(当天券优惠金额)),1) as ROI 
from pos_imf GROUP BY mbr_level_name) a
LEFT JOIN (SELECT mbr_level_name,count(distinct mbr_id) as 下单会员数 from pos_imf where 当天实收消费金额 is not NULL and 当天实收消费金额>0 GROUP BY mbr_level_name) b on b.mbr_level_name=a.mbr_level_name-- 统计召回数量
LEFT JOIN (SELECT mbr_level_name,count(distinct mbr_id) as 会员总数 from pos_imf GROUP BY mbr_level_name) c on c.mbr_level_name=a.mbr_level_name;-- 统计召回数量


SELECT COUNT(distinct 会员编码) from exp_imformation where 是否发券='1';
