--@exclude_input=alg_prd.ods_store_around_poi_mf
--odps sql 
--********************************************************************--
--创建时间:2024-06-27 10:06:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

INSERT OVERWRITE TABLE alg_prd.ads_store_poi_features_df PARTITION (ds='${bizdate}')
SELECT
  store_code,
  store_name,
  SUBSTRING_INDEX(type, ';', 1) AS type_father,
  SUBSTRING_INDEX(REPLACE(type,SUBSTRING_INDEX(type, ';', 1) || ';',''), ';', 1) AS type_son,
  poi_id,
  name,
  tag,
  address,
  location,
  distance,
  tel,
  postcode,
  website,
  email,
  parking_type,
  floor,
  rating,
  cost,
  business_area
FROM alg_prd.ods_store_around_poi_mf
WHERE ds = MAX_PT('alg_prd.ods_store_around_poi_mf')
;
