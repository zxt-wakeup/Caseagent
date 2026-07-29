--odps sql 
--********************************************************************--
--创建时间:2023-09-04 11:10:25
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_supply_scm_material_safe_day_view_df PARTITION(ds='${bizdate}')


SELECT
CAST(CAST(a.matnr AS BIGINT) AS STRING) as material_code, 
b.maktx as material_name,
meins as material_base_unit_code,
mhdhb as safe_day
FROM 
udi.ods_chain_mara_df a 
LEFT JOIN 
udi.ods_chain_makt_df b
on a.matnr = b.matnr and a.ds=b.ds
WHERE 
a.ds='${bizdate}'
;


-- drop table IF EXISTS alg_prd.ads_supply_scm_material_safe_day_view_df;
-- CREATE TABLE alg_prd.ads_supply_scm_material_safe_day_view_df(
-- 	material_code STRING COMMENT '映射物料编码',
-- 	material_name STRING COMMENT '映射物料名称',
-- 	material_base_unit_code STRING COMMENT '基本开货单位'，
-- 	safe_day STRING COMMENT '保质期'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='物料保质期表');