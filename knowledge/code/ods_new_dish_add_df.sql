--@exclude_input=alg_prd.src_new_dish_add_df
--odps sql 
--********************************************************************--
--创建时间:2023-04-04 17:38:06
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS 
(
SELECT 
REPLACE (REPLACE (REPLACE(txzt_text,'[',''),']',''),"'",'')  AS txzt_text
FROM 
alg_prd.src_new_dish_add_df
WHERE ds='${bizdate}'
)
INSERT OVERWRITE TABLE alg_prd.ods_new_dish_add_df PARTITION (ds = '${bizdate}')
SELECT  TRIM(SPLIT_PART(txzt_text,',',1))   AS store_code
      ,TRIM(split_part(txzt_text,',',2))  AS store_name
      ,TRIM(split_part(txzt_text,',',3))  AS dish_code
      ,TRIM(split_part(txzt_text,',',4))  AS dish_unicode
      ,TRIM(split_part(txzt_text,',',5))  AS dish_name
      ,TRIM(split_part(txzt_text,',',6))  AS sx_effect_time
      ,TRIM(split_part(txzt_text,',',7))  AS dish_type_children_code
      ,TRIM(split_part(txzt_text,',',8))  AS dish_type_children_name
      ,TRIM(split_part(txzt_text,',',9))  AS area_city_name
      ,TRIM(split_part(txzt_text,',',10))  AS area_city_id
      ,TRIM(split_part(txzt_text,',',11))  AS pro_name
      ,TRIM(split_part(txzt_text,',',12))  AS pro_id
      ,TRIM(split_part(txzt_text,',',13))  AS day_of_week
FROM tb;


--SELECT * FROM alg_prd.ods_new_dish_add_df WHERE ds = '${bizdate}';
