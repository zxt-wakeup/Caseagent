--@exclude_input=argo_2.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2026-02-02 10:51:48
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table argo_2.dwd_material_recommend_num_di(
--     store_code STRING COMMENT '门店编码',
-- 	 shopid STRING COMMENT 'pos的门店id',
-- 	 shopname STRING COMMENT '门店名称',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 recommendnum STRING COMMENT '推荐数量',
-- 	 recommendunit STRING COMMENT '推荐数量单位名称',
-- 	 recommendunitcode STRING COMMENT '推荐数量单位code',
-- 	 turnunitcode STRING COMMENT '转换单位Code',
-- 	 turnunitname STRING COMMENT '转换单位名称',
-- 	 sourcecode STRING COMMENT '蜀海物料单位标识',
-- 	 unitdenominator STRING COMMENT '分母',
-- 	 unitmolecule STRING COMMENT '分子',
-- 	 orderdate STRING COMMENT '订货日',
-- 	 currentdate STRING COMMENT '计算时间',
-- 	 `version` STRING COMMENT '版本号',
-- 	 calc_log STRING COMMENT '日志',
-- 	 err_log STRING COMMENT '错误日志',
-- 	 `status` INT COMMENT '状态(0 无效，1 有效)',
-- 	 business_type STRING COMMENT 'ZS/FZS'
-- )
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES (
-- 	 'comment'='智能开货推荐表(策略输出数据)');

insert overwrite table argo_2_dev.dwd_material_recommend_num_di partition(ds='${todayhh}')
SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  '${today}' || '${hh}' || '0000' AS version,
  calc_log,
  err_log,
  status,
  business_type
 FROM argo_2_dev.ads_material_recommend_num_di
 WHERE ds LIKE 'batch%'
 GROUP BY 
   store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  calc_log,
  err_log,
  status,
  business_type
 ;