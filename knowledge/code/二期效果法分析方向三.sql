select COUNT(1) from uat.zzf_mbr_id_siyu0906_chuda;


select count(1) FROM  alg_prd_dev.hzy_toward3_end a;



SELECT count(1) from hzy_ana_towawrd_three;
drop TABLE if EXISTS hzy_ana_towawrd_three;
CREATE TABLE hzy_ana_towawrd_three AS
SELECT  a.mbr_id,
        CASE  
            WHEN  随机数<0.6 THEN 1
            WHEN 随机数<0.8 THEN 2
            ELSE 3 end as 类型
        ,a.最终券 as 最终折扣券
        ,b.benefit_name AS 领取的券
        ,b.remark
        ,b.is_hx
        ,b.verifi_time
        ,b.check_code
FROM    alg_prd_dev.hzy_toward3_end a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905
                AND     remark LIKE "%私域-8月算法%"
            ) b
ON      a.mbr_id = b.mbr_id
WHERE  EXISTS (
                SELECT  1
            FROM    uat.zzf_mbr_id_siyu0906_chuda b
            WHERE   a.mbr_id = b.mbr_id
)
;

-- 券
SELECT 最终折扣券,count(最终折扣券) as 总人数,count(领取的券) as 领取人数,sum(if(is_hx='Y',1,0)) 核销人数 , 
round(count(领取的券)/count(最终折扣券),6) as 领取率,
round(sum(if(is_hx='Y',1,0))/count(最终折扣券),6) as 发券核销率,
sum(if(is_hx='Y',1,0))/count(领取的券) as 领券核销率
from hzy_ana_towawrd_three GROUP BY 最终折扣券;
--
-- 券 分方向
SELECT 类型,最终折扣券,count(最终折扣券) as 总人数,count(领取的券) as 领取人数,sum(if(is_hx='Y',1,0)) 核销人数 , 
round(count(领取的券)/count(最终折扣券),6) as 领取率,
round(sum(if(is_hx='Y',1,0))/count(最终折扣券),6) as 发券核销率,
sum(if(is_hx='Y',1,0))/count(领取的券) as 领券核销率
from hzy_ana_towawrd_three GROUP BY 类型,最终折扣券;

-- 不分券
SELECT count(最终折扣券) as 总人数,count(领取的券) as 领取人数,sum(if(is_hx='Y',1,0)) 核销人数 , 
count(领取的券)/count(最终折扣券) as 领取率,
sum(if(is_hx='Y',1,0))/count(最终折扣券) as 发券核销率,
sum(if(is_hx='Y',1,0))/count(领取的券) as 领券核销率
from hzy_ana_towawrd_three ;

----
-- SELECT benefit_name,count(benefit_name),SUM(if(is_hx='Y',1,0)) as 核销量 , SUM(if(is_hx='Y',1,0))/count(benefit_name) as 核销率 FROM edw_prd.dwd_mbr_new_coupon_record_df
--             WHERE ds = 20240905 and remark LIKE "%私域-8月算法%" GROUP BY benefit_name;


--------- 方向二 用券的情况
SELECT  a.mbr_id
        ,a.最终折扣券
        ,b.bill_time
        ,b.discount_rate
        ,b.busi_table_cou
        ,b.actual_bill_money as 实收金额
        ,b.store_type
        ,b.etl_time
        ,b.bill_money
        ,b.bill_origin_money - b.actual_bill_money as 优惠金额
        ,b.account_money
        ,b.reduce_money
        ,b.last_bill_time
        ,b.ds
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905 where a.is_hx = 'Y' 
;



--  平均优惠、出单情况
SELECT avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
;


-- 0918平均优惠、出单情况
SELECT avg(b.actual_bill_money) as 桌均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 桌均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
        ,SUM(b.actual_bill_money) as 总实收
        ,SUM(b.bill_origin_money - b.actual_bill_money) as 总优惠
        ,count(a.mbr_id) as 出单次数
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
;

---- 分券类型
SELECT 最终折扣券,avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
GROUP BY 最终折扣券
;
-- 看三个方向 平均优惠、出单情况
SELECT 类型,avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
GROUP BY 类型;

select 类型,count(DISTINCT mbr_id) from    hzy_ana_towawrd_three a GROUP BY 类型;

-- 看三个方向、券类型、 平均优惠、出单、召回率、召回用户数
SELECT a.类型,a.最终折扣券,round(a.平均实收,3) as 平均实收,round(a.平均优惠,3) as 平均优惠,round(a.召回用户数/b.总人数,7) as 召回率,a.召回用户数 from(
SELECT 类型,最终折扣券,avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_three a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
GROUP BY 类型,最终折扣券) a
left join    (select 类型,最终折扣券,count(distinct mbr_id) as 总人数 from hzy_ana_towawrd_three GROUP BY 类型,最终折扣券) b ON a.类型 = b.类型 AND a.最终折扣券 = b.最终折扣券 ;





-- 看触达人群的出单情况
select count(distinct mbr_id) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠 
from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_ana_towawrd_three a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and b.ds <= 20240905) b on a.mbr_id = b.mbr_id);



-- 看触达人群的出单情况 分三个方向
select 类型,count(distinct mbr_id) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠 
from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_ana_towawrd_three a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and b.ds <= 20240905) b on a.mbr_id = b.mbr_id) GROUP BY 类型;


--
select 类型,最终折扣券,count(distinct mbr_id) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠 
from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_ana_towawrd_three a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and b.ds <= 20240905) b on a.mbr_id = b.mbr_id) GROUP BY 类型,最终折扣券;
--- 
-- select a.*,b.mbr_id as 出单用户编码,
-- b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 ,bill_time as 时间
-- from hzy_ana_towawrd_three a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815) b on a.mbr_id = b.mbr_id where b.mbr_id is not null;


--- 分析下业务侧的情况

select count(1) from hzy_busi_ana;

--- 
set odps.sql.hive.compatible=true;
drop table if EXISTS hzy_busi_ana;
create table hzy_busi_ana as 
with linshi2 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),

linshi3 as ( -- 对照组
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005404','1005409','1005414','1005419') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),

linshi1 as (
    SELECT mbr_id from (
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
) b ON a.mbr_id = b.unionid) a  where not EXISTS (select 1 from linshi2 b WHERE a.mbr_id = b.mbr_id)
and not EXISTS (select 1 from linshi3 b WHERE a.mbr_id = b.mbr_id)
and EXISTS (
                SELECT  1
            FROM    uat.zzf_mbr_id_siyu0906_chuda b
            WHERE   a.mbr_id = b.mbr_id))

select * from linshi1;
-- 看整体
set odps.sql.hive.compatible=true;

SELECT count(a.mbr_id) as 总人数,count(b.mbr_id) as 领券人数,sum(if(is_hx='Y',1,0)) as 核销数量
FROM hzy_busi_ana a left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905 and 
                remark LIKE '%私域-8月四海%' and activity_create_time>=from_unixtime(unix_timestamp('2024-08-15', 'yyyy-MM-dd'))  )b 
                on a.mbr_id = b.mbr_id ;


--- 看各个券的核销情况 
set odps.sql.hive.compatible=true;

SELECT b.remark, count(a.mbr_id) as 总人数,count(b.mbr_id) as 领券人数,sum(if(is_hx='Y',1,0)) as 核销数量
FROM hzy_busi_ana a left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905 and 
                remark LIKE '%私域-8月四海%' and activity_create_time>=from_unixtime(unix_timestamp('2024-08-15', 'yyyy-MM-dd'))  )b 
                on a.mbr_id = b.mbr_id GROUP BY b.remark;


--- 看用券的平均优惠情况
set odps.sql.hive.compatible=true;

SELECT avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT a.mbr_id) as 召回用户数
FROM    
(SELECT a.mbr_id,b.check_code,b.is_hx,b.remark
FROM hzy_busi_ana a left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905 and 
                remark LIKE '%私域-8月四海%' and activity_create_time>=from_unixtime(unix_timestamp('2024-08-15', 'yyyy-MM-dd'))  )b 
                on a.mbr_id = b.mbr_id) a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905 where a.is_hx = 'Y'
;



----- 看业务触达人群的出单情况
-- 看触达人群的出单情况
select count(distinct mbr_id) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠  from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_busi_ana a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and b.ds<=20240905) b on a.mbr_id = b.mbr_id);


--- 对照组触达情况
set odps.sql.hive.compatible=true;
with linshi3 as ( -- 对照组
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005404','1005409','1005414','1005419') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid)
--- 统计对照组的情况
select count(distinct mbr_id) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,avg(实收) as 实收,avg(优惠) as 优惠 from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from linshi3 a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and b.ds<=20240905) b on a.mbr_id = b.mbr_id);

--- 看各个券的核销情况 ? 对照组 应该没有券才对！！！！ 这里只是做一个验证。 只有1个有券，没问题。
---
-- SELECT b.remark, count(a.mbr_id) as 总人数,count(b.mbr_id) as 领券人数,sum(if(is_hx='Y',1,0)) as 核销数量
-- FROM linshi3 a left JOIN (select * from edw_prd.dwd_mbr_new_coupon_record_df
--                 WHERE   ds = 20240905 and 
--                 remark LIKE '%私域-8月四海%' and activity_create_time>=from_unixtime(unix_timestamp('2024-08-15', 'yyyy-MM-dd'))  )b 
--                 on a.mbr_id = b.mbr_id GROUP BY b.remark;


----- 看下业务这部分人群的类型
with table3 as (--- 业务6-8月触达情况
    SELECT a.*,if(b.mbr_id is not null ,1,0) as 是否领券,b.is_hx from hzy_ai_help_sale0808_b a 
left JOIN (SELECT mbr_id,template_id,is_hx FROM edw_prd.dwd_mbr_new_coupon_record_df
            WHERE ds = 20240905) b on a.mbr_id = b.mbr_id and a.券id = b.template_id
),
table4 as(SELECT a.*,if(b.是否领券 is not null ,1,0) as 是否在历史人群中, b.是否领券,b.is_hx,b.券类型,b.券类别 from hzy_busi_ana a left JOIN  table3 b on a.mbr_id=b.mbr_id) 
SELECT 是否在历史人群中,count(是否在历史人群中) as 总人数,sum(是否领券) 领券总人群,sum(if(is_hx='Y',1,0)) as 核销总人数 from table4 GROUP BY 是否在历史人群中;


with table3 as (--- 业务6-8月触达情况
    SELECT a.*,if(b.mbr_id is not null ,1,0) as 是否领券,b.is_hx from hzy_ai_help_sale0808_b a 
left JOIN (SELECT mbr_id,template_id,is_hx FROM edw_prd.dwd_mbr_new_coupon_record_df
            WHERE ds = 20240905) b on a.mbr_id = b.mbr_id and a.券id = b.template_id
),
table4 as(SELECT a.mbr_id,if(b.是否领券 is not null ,1,0) as 是否在历史人群中, b.是否领券,b.is_hx,b.券类型,b.券类别 from hzy_ana_towawrd_three a left JOIN  table3 b on a.mbr_id=b.mbr_id) 
SELECT 是否在历史人群中,count(是否在历史人群中) as 总人数,sum(是否领券) 领券总人群,sum(if(is_hx='Y',1,0)) as 核销总人数 from table4 GROUP BY 是否在历史人群中;


-- 关联marking
with table1 as (
    select a.mbr_id,'算法' as type1 from hzy_ana_towawrd_three a
    union all
    select b.mbr_id,'业务' as type1 from hzy_busi_ana b

),
table3 as (
select mbr_id, DATEDIFF(
  CAST('2024-08-15' AS DATE), busi_date) as diff 
  from edw_prd.dws_mbr_pos_bill_di b where b.ds<20240815 and b.ds>20210815
),
table2 as (
    select a.*,bill_count as 历史完单量,b.bill_cycle as 出单周期,bill_count_3 as 近期完单量,b.avg_reduce_money as 平均优惠金额,b.hx_pro as 券核销比例,b.reduce_money_pro as 优惠订单中平均优惠占比
    ,b.bill_pre_pro as 优惠订单占比
    ,b.average_reduce_money as 平均优惠占比 ,b.mbr_level_name,c.diff as 最近一次出单 from table1 a left join alg_prd.dwd_mbr_marketing_df b on a.mbr_id = b.mbr_id and b.ds=20240814
    left join table3 c on a.mbr_id = c.mbr_id
)

select type1, avg(平均优惠金额) as 平均优惠金额,avg(历史完单量) as 历史完单量,avg(出单周期) as 出单周期,avg(平均优惠占比) as 平均优惠占比,avg(最近一次出单) from table2 GROUP BY type1;

select mbr_id,max(busi_date) from edw_prd.dws_mbr_pos_bill_di b where b.ds>20171021 group by mbr_id;




-- 关联marking
with table1 as (
    select a.mbr_id,'算法' as type1 from hzy_ana_towawrd_three a
    union all
    select b.mbr_id,'业务' as type1 from hzy_busi_ana b

),
table3 as (
    select mbr_id,min(diff) as 最近一次出单 from (
select mbr_id, DATEDIFF(
  CAST('2024-08-15' AS DATE), busi_date) as diff 
  from edw_prd.dws_mbr_pos_bill_di b where b.ds<20240815 and b.ds>20210815) GROUP BY mbr_id
),
table2 as (
    select a.*,bill_count as 历史完单量,b.bill_cycle as 出单周期,bill_count_3 as 近期完单量,b.avg_reduce_money as 平均优惠金额,b.hx_pro as 券核销比例,b.reduce_money_pro as 优惠订单中平均优惠占比
    ,b.bill_pre_pro as 优惠订单占比
    ,b.average_reduce_money as 平均优惠占比 ,b.mbr_level_name,c.最近一次出单 as 最近一次出单 from table1 a left join alg_prd.dwd_mbr_marketing_df b on a.mbr_id = b.mbr_id and b.ds=20240814
    left join table3 c on a.mbr_id = c.mbr_id
)

-- select type1,count(distinct mbr_id), avg(平均优惠金额) as 平均优惠金额,avg(历史完单量) as 历史完单量,avg(出单周期) as 出单周期,avg(平均优惠占比) as 平均优惠占比,avg(最近一次出单) from table2 GROUP BY type1;

select type1,mbr_level_name,count(distinct mbr_id) from table2 GROUP BY type1,mbr_level_name;

