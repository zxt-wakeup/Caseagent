-- DROP TABLE alg_prd_dev.hzy_touch_failure_userid;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.hzy_touch_failure_userid(
-- 	unionId STRING) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='二期触达失败用户');

drop TABLE if EXISTS hzy_ana_towawrd_two;
CREATE TABLE hzy_ana_towawrd_two AS
WITH linshi1 AS 
(
    SELECT  a.unionid
            ,b.mbr_id
    FROM    alg_prd_dev.hzy_touch_failure_userid a
    LEFT JOIN   (
                    SELECT  mbr_id
                            ,unionid
                    FROM    cmdm.dim_mbr_private_basic
                    WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                    GROUP BY mbr_id
                             ,unionid
                ) b
    ON      a.unionId = b.unionid
    WHERE   a.ds = MAX_PT("alg_prd_dev.hzy_touch_failure_userid")
)SELECT  a.会员编码
        ,a.是否企微用户
        ,a.7天内触达
        ,a.是否有券
        ,a.近30天是否完单
        ,a.沉默等级
        ,a.会员等级
        ,a.完单分组
        ,a.优惠权重分组
        ,a.会员时长分组
        ,a.平均单价分组
        ,a.平均优惠金额
        ,a.优惠订单中平均优惠占比
        ,a.折扣券
        ,a.折扣券二
        ,a.实验对照
        ,a.rn
        ,a.是否在一期用户中
        ,a.一期券类型
        ,a.coupon_code
        ,a.最终折扣券
        ,a.类型
        ,b.benefit_name AS 领取的券
        ,b.remark
        ,b.is_hx
        ,b.verifi_time
        ,b.check_code
FROM    alg_prd_dev.hzy_mbr_user_new_end_0815 a
LEFT JOIN   (
                SELECT  *
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20240905
                AND     remark LIKE "%私域-8月算法%"
            ) b
ON      a.会员编码 = b.mbr_id
WHERE   实验对照 = 1
and EXISTS (
                SELECT  1
            FROM    uat.zzf_mbr_id_siyu0906_chuda b
            WHERE   a.会员编码 = b.mbr_id
) 
;
SELECT count(1) from hzy_ana_towawrd_two;
-- 券
SELECT 最终折扣券,count(最终折扣券) as 总人数,count(领取的券) as 领取人数,sum(if(is_hx='Y',1,0)) 核销人数 , 
round(count(领取的券)/count(最终折扣券),3) as 领取率,
round(sum(if(is_hx='Y',1,0))/count(最终折扣券),3) as 发券核销率,
sum(if(is_hx='Y',1,0))/count(领取的券) as 领券核销率
from hzy_ana_towawrd_two GROUP BY 最终折扣券;


-- 不分券
SELECT count(最终折扣券) as 总人数,count(领取的券) as 领取人数,sum(if(is_hx='Y',1,0)) 核销人数 , 
count(领取的券)/count(最终折扣券) as 领取率,
sum(if(is_hx='Y',1,0))/count(最终折扣券) as 发券核销率,
sum(if(is_hx='Y',1,0))/count(领取的券) as 领券核销率
from hzy_ana_towawrd_two ;

----
-- SELECT benefit_name,count(benefit_name),SUM(if(is_hx='Y',1,0)) as 核销量 , SUM(if(is_hx='Y',1,0))/count(benefit_name) as 核销率 FROM edw_prd.dwd_mbr_new_coupon_record_df
--             WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and remark LIKE "%私域-8月算法%" GROUP BY benefit_name;


--------- 方向二 用券的情况
-- SELECT  a.会员编码
--         ,a.最终折扣券
--         ,b.bill_time
--         ,b.discount_rate
--         ,b.busi_table_cou
--         ,b.actual_bill_money as 实收金额
--         ,b.store_type
--         ,b.etl_time
--         ,b.bill_money
--         ,b.bill_origin_money - b.actual_bill_money as 优惠金额
--         ,b.account_money
--         ,b.reduce_money
--         ,b.last_bill_time
--         ,b.ds
-- FROM    hzy_ana_towawrd_two a
-- LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
-- ON      a.check_code = b.pos_id
-- AND     b.ds > 20240813 and b.ds <= 20240905 where a.is_hx = 'Y' 
-- ;
-- 平均优惠、出单情况。
SELECT avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_two a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
;

-- 0918平均优惠、出单情况
SELECT avg(b.actual_bill_money) as 桌均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 桌均优惠
        ,count(DISTINCT a.会员编码) as 召回用户数
        ,SUM(b.actual_bill_money) as 总实收
        ,SUM(b.bill_origin_money - b.actual_bill_money) as 总优惠
        ,count(a.会员编码) as 出单次数
FROM    hzy_ana_towawrd_two a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
;

SELECT 最终折扣券,avg(b.actual_bill_money) as 平均实收
        ,AVG(b.bill_origin_money - b.actual_bill_money) as 平均优惠
        ,count(DISTINCT mbr_id) as 召回用户数
FROM    hzy_ana_towawrd_two a
LEFT JOIN edw_prd.dws_mbr_pos_bill_di b
ON      a.check_code = b.pos_id
AND     b.ds > 20240813 and b.ds <= 20240905  where a.is_hx = 'Y'
GROUP BY 最终折扣券
;
-- select SUM(bill_money),sum(bill_origin_money)   from edw_prd.dws_mbr_pos_bill_di  where ds>=20230101 and ds<20230822;-- 243
-- select SUM(bill_money),sum(bill_origin_money)   from edw_prd.dws_mbr_pos_bill_di  where ds>=20240101 and ds<20240822;-- 276


-- 看触达人群的出单情况
select count(distinct 会员编码) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠  from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_ana_towawrd_two a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and  b.ds <= 20240905 ) b on a.会员编码 = b.mbr_id);
----
-- 分券，看触达人群的出单情况
select 最终折扣券,count(distinct 会员编码) as 总人数,count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,sum(实收) as 总实收,sum(优惠) as 总优惠,
avg(实收) as 桌均实收,avg(优惠) as 桌均优惠  from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from hzy_ana_towawrd_two a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and  b.ds <= 20240905 ) b on a.会员编码 = b.mbr_id) GROUP BY 最终折扣券;


--- 
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 ,bill_time as 时间
from hzy_ana_towawrd_two a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and  b.ds <= 20240905 ) b on a.会员编码 = b.mbr_id where b.mbr_id is not null;



SELECT  avg(this_last_interval_days)

FROM    edw_prd.dws_mbr_pos_bill_di b
WHERE   b.ds >= 20240815 and  b.ds <= 20240905
AND     
EXISTS(
            SELECT  1
            FROM    hzy_ana_towawrd_two c
            WHERE   b.mbr_id = c.会员编码
        ) 
;

--- 看下方向一 8.15的
-- 看触达人群的出单情况
select count(distinct 出单用户编码) as 出单用户数,count(出单用户编码) as 出单量,avg(实收) as 实收,avg(优惠) as 优惠 from(
select a.*,b.mbr_id as 出单用户编码,
b.actual_bill_money as 实收, b.bill_origin_money - b.actual_bill_money as 优惠 
from alg_prd_dev.hzy_mbr_user_new_end_0815 a left JOIN (select * from edw_prd.dws_mbr_pos_bill_di b where b.ds>=20240815 and  b.ds <= 20240905) b on a.会员编码 = b.mbr_id);