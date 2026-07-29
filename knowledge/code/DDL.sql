--odps sql 
--********************************************************************--
--创建时间:2022-08-17 15:22:01
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- INSERT INTO TABLE alg_prd.ods_store_around_poi_mf PARTITION (ds = '20220817')
-- SELECT
--   store_code,
--   store_name,
--   type,
--   poi_id,
--   name,
--   tag,
--   address,
--   location,
--   distance,
--   tel,
--   postcode,
--   website,
--   email,
--   parking_type,
--   floor,
--   rating,
--   cost,
--   business_area
--  FROM alg_prd.ods_store_around_poi_mf
--  WHERE ds = '20220815' 
-- ;


-- SELECT store_name,count(*) FROM alg_prd.ods_store_around_poi_mf WHERE ds = '20220817'
-- GROUP BY store_name
-- ;

-- SELECT store_name,count(*) FROM alg_prd.ods_store_around_poi_mf WHERE ds = '20220815'
-- GROUP BY store_name
-- ;

-- SELECT * FROM alg_prd.ods_store_around_poi_mf WHERE ds = '20220817'
-- ;



SELECT  store_name
        ,COUNT(*)
FROM    alg_prd.ods_store_around_poi_mf
WHERE   ds = '20220817'
GROUP BY store_name
;

SELECT  *
FROM    alg_prd.ods_store_around_poi_mf
WHERE   ds = '20220817'
and store_code = '111291'
;

SELECT * FROM cmdm.dim_pub_store_basic_simple where ds = '20220818' AND city_name = '天津市'
;



select * from uat.liuj_store_temp_01