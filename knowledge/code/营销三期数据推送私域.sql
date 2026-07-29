-- CREATE TABLE IF NOT EXISTS alg_prd.oned_mbr_marketing_user_coupon_type_qw1(
-- 	mbr_id STRING,
-- 	 avg_money STRING,
-- 	 avg_reduce INT,
-- 	 user_type INT
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true');

---------- 注意insert into！！！！！！！！！！！
INSERT OVERWRITE  table volce_cdp.ads_algo_mbr_coupon_type_p3_qw_coupon PARTITION (ds='${bizdate}')
SELECT  mbr_id
        ,user_type
        ,'三期私域-50%人群'
FROM    alg_prd.oned_mbr_marketing_user_coupon_type_qw1  where ds = '20241120';
-- and mbr_id not in (SELECT mbr_id from alg_prd.oned_mbr_marketing_user_coupon_type_qw1 where ds ='meiju');

-- SELECT
--   mbr_id,
--   avg_money,
--   avg_reduce,
--   user_type,
--   ds
--  FROM alg_prd.oned_mbr_marketing_user_coupon_type_qw1
--  WHERE ds = '20241120';