-- DROP TABLE if EXISTS alg_prd_dev.oned_mbr_marketing_user_coupon_type;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.oned_mbr_marketing_user_coupon_type(
-- 	mbr_id STRING,
--     avg_money STRING,
--     avg_reduce INT,
--     coupon_type STRING,
--     discount_rate DOUBLE,
--     coupon_end_stra  STRING,
--     user_type INT 
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC   
-- TBLPROPERTIES ('columnar.nested.type'='true');
-- DROP TABLE if EXISTS alg_prd.oned_mbr_marketing_user_coupon_type;
-- CREATE TABLE IF NOT EXISTS alg_prd.oned_mbr_marketing_user_coupon_type(
-- 	mbr_id STRING,
--     avg_money STRING,
--     avg_reduce INT,
--     coupon_type STRING,
--     discount_rate DOUBLE,
--     coupon_end_stra  STRING,
--     user_type INT 
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC   
-- TBLPROPERTIES ('columnar.nested.type'='true');
INSERT OVERWRITE table volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon PARTITION (ds='${bizdate}')
SELECT  b.mbr_id
        ,user_type
        ,c.decrypt_mobile
FROM    alg_prd.oned_mbr_marketing_user_coupon_type b
left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN') c
on b.mbr_id = c.mbr_id
WHERE   b.ds = 20250107
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20250107' and s_id='1009612' and d.mbr_id=b.mbr_id);
-- ;
-- SELECT * from udi.src_cdp_segmentations_detail_di_new d 
--     where d.ds ='20241115' and s_id='1008118';
-- WITH   table0 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN ('1008038') and ds >20241101
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
-- SELECT * from table0;
-- SELECT  user_type,count(1)
-- FROM    alg_prd.oned_mbr_marketing_user_coupon_type b
-- left JOIN (SELECT   ds
--             ,mbr_id
--         ,reg_time --注册时间
--         ,mbr_mobile --注册渠道(参考枚举值)
--         ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
--         ,mbr_level_name
-- FROM    cmdm.dim_mbr_basic --会员基础信息表
-- WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
-- AND     mbr_country = 'CN') c
-- on b.mbr_id = c.mbr_id
-- WHERE   b.ds = MAX_PT('alg_prd.oned_mbr_marketing_user_coupon_type')
-- and decrypt_mobile is not null GROUP BY user_type;


-- SELECT  user_type,COUNT(1)
-- FROM    alg_prd.oned_mbr_marketing_user_coupon_type b WHERE ds=MAX_PT('alg_prd.oned_mbr_marketing_user_coupon_type') GROUP BY user_type;


CREATE table hzy_send_123 as 
SELECT mbr_id from volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon');


SELECT * from volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon') and  phone_number is  null ;

--
SELECT  user_type,count(1)
 FROM alg_prd.oned_mbr_marketing_user_coupon_type
 WHERE ds = '20250107' group by user_type;


--
select count(1)
FROM    alg_prd.oned_mbr_marketing_user_coupon_type b
left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN') c
on b.mbr_id = c.mbr_id
WHERE   b.ds = 20250107
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20250107' and s_id='1009612' and d.mbr_id=b.mbr_id);

--

select mbr_type,count(1) from volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon where ds = 20250106 group by mbr_type;