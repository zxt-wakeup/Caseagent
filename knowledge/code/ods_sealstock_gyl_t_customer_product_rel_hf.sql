--odps sql 
--********************************************************************--
--创建时间:2025-12-10 15:09:28
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE argo_2.ods_sealstock_gyl_t_customer_product_rel_hf PARTITION (ds = '${todayhh}')
SELECT
  id,
  corp_code,
  customer_code,
  source_code,
  sku_code,
  spu_code,
  storage_type,
  storage_code,
  is_default,
  min_quantity,
  creator,
  create_time,
  last_modifier,
  last_modify_time,
  status,
  category_third_id,
  sku_name,
  sku_type,
  sap_code,
  unit_name,
  unit_code,
  sku_specs,
  sku_name_py_full,
  sku_name_py_short,
  business_type,
  tag,
  tenant_code,
  instance_code,
  supply_tenant_code,
  supply_instance_code,
  min_quantity_type,
  limit_quantity_day,
  limit_quantity_end_date,
  gyl_create_time,
  gyl_update_time
 FROM argo_2.src_sealstock_gyl_t_customer_product_rel_hf
 WHERE ds = '${todayhh}' 


-- CREATE TABLE IF NOT EXISTS argo_2.ods_sealstock_gyl_t_customer_product_rel_hf(
-- 	id BIGINT COMMENT '主键',
-- 	 corp_code STRING COMMENT '租户编码',
-- 	 customer_code STRING COMMENT '客户编码',
-- 	 source_code STRING COMMENT 'gaia系统的商品编码',
-- 	 sku_code STRING COMMENT 'sku编码',
-- 	 spu_code STRING COMMENT '商品spu编码',
-- 	 storage_type STRING COMMENT '分库类型',
-- 	 storage_code BIGINT COMMENT '分库编码',
-- 	 is_default STRING COMMENT '是否通用(1:通用,0:个性化)',
-- 	 min_quantity DECIMAL(38,18) COMMENT '最小起订量',
-- 	 creator STRING COMMENT '创建人',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 last_modifier STRING COMMENT '最后修改人',
-- 	 last_modify_time DATETIME COMMENT '最后修改时间',
-- 	 `status` BIGINT COMMENT '状态:1有效,0无效',
-- 	 category_third_id STRING COMMENT '商品三级分类id',
-- 	 sku_name STRING COMMENT 'sku名称',
-- 	 sku_type BIGINT COMMENT '商品类型1:自营,2带仓',
-- 	 sap_code STRING COMMENT 'sap编码',
-- 	 unit_name STRING COMMENT '单位名称',
-- 	 unit_code STRING COMMENT '单位编码',
-- 	 sku_specs STRING COMMENT '商品规格',
-- 	 sku_name_py_full STRING COMMENT 'sku名称拼音全拼',
-- 	 sku_name_py_short STRING COMMENT 'sku名称拼音简拼',
-- 	 business_type STRING COMMENT '业务类型：ZS/FZS',
-- 	 tag BIGINT COMMENT '标签，0默认，1员工餐无效，2员工餐有效',
-- 	 tenant_code STRING COMMENT '租户编码',
-- 	 instance_code STRING COMMENT '实例编码',
-- 	 supply_tenant_code STRING COMMENT '供货方租户编号',
-- 	 supply_instance_code STRING COMMENT '供货方租户实例编号',
-- 	 min_quantity_type BIGINT COMMENT '起订类型（1 最小起订数量，2 倍数起订数量）',
-- 	 limit_quantity_day DECIMAL(38,18) COMMENT '每天限购数量',
-- 	 limit_quantity_end_date DATETIME COMMENT '限购失效日期',
-- 	 gyl_create_time DATETIME COMMENT '创建时间',
-- 	 gyl_update_time DATETIME COMMENT '更新时间'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='客户商品关系表') 
-- LIFECYCLE 36500;