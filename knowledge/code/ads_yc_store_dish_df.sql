--odps sql 
--********************************************************************--
--创建时间:2026-01-08 16:19:01
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


insert overwrite table argo_2.ads_yc_store_dish_df PARTITION (ds = '${today}')
SELECT
    a.id,
  a.group_code,
  a.brand_code,
  a.shop_code,
  c.store_name,
  c.shop_id,
  a.dish_code,
  a.dish_name,
GET_JSON_OBJECT(b.attr_value,'$.specCode') AS spec_code,
GET_JSON_OBJECT(b.attr_value,'$.specName') AS spec_name ,
GET_JSON_OBJECT(b.attr_value,'$.dishSpecCode') AS dish_unioncode ,
  a.area,
  a.category_code,
  a.dish_type,
  a.eff_status,
  a.eff_time,
  a.date_sensitive,
  a.time_sensitive,
  a.state,
  a.attributes,
  a.remark,
  a.version,
  a.create_time,
  a.create_by,
  a.create_name,
  a.update_time,
  a.update_by,
  a.update_name
 FROM udi.src_yq_shop_dish_df a 
 left join udi.src_yq_shop_dish_relate_df b 
 on a.dish_code = b.dish_code AND  a.shop_code = b.shop_code
 and b.relate_type = 1
 left join  udi.src_supply_td_shop_hf c
 on a.shop_code = c.yc_shop_code
 WHERE a.ds = MAX_PT('udi.src_yq_shop_dish_df') 
 and b.ds = MAX_PT('udi.src_yq_shop_dish_relate_df')
 and c.pt = MAX_PT('udi.src_supply_td_shop_hf');



-- CREATE TABLE IF NOT EXISTS argo_2.ads_yc_store_dish_df(
-- 	id BIGINT COMMENT 'id',
-- 	 group_code STRING COMMENT '集团编码',
-- 	 brand_code STRING COMMENT '品牌编码',
-- 	 shop_code STRING COMMENT '门店编码',
--      store_name STRING COMMENT '门店名称',
--      shop_id STRING COMMENT '门店id',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_name STRING COMMENT '菜品名称',
--      spec_code STRING COMMENT '规格编码',
-- 	 spec_name STRING COMMENT '规格名称',
--      dish_unicode STRING COMMENT '菜品短编码',
-- 	 area BIGINT COMMENT '产品归属 0:总部 1:大区',
-- 	 category_code STRING COMMENT '所属分类',
-- 	 dish_type BIGINT COMMENT '菜品类型 1普通菜品，2锅底 4套餐',
-- 	 eff_status BIGINT COMMENT '上架状态： 0 下架，1 上架',
-- 	 eff_time DATETIME COMMENT '生效时间',
-- 	 date_sensitive BIGINT COMMENT '限制时间售卖 0 不限制 1 限制',
-- 	 time_sensitive BIGINT COMMENT '限制时段售卖 0 不限制 1 限制',
-- 	 state BIGINT COMMENT '逻辑删除状态，1正常，0逻辑删除',
-- 	 attributes STRING COMMENT '扩展信息',
-- 	 remark STRING COMMENT '备注',
-- 	 `version` BIGINT COMMENT '数据版本号',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 create_by STRING COMMENT '创建人',
-- 	 create_name STRING COMMENT '创建人名称',
-- 	 update_time DATETIME COMMENT '修改时间',
-- 	 update_by STRING COMMENT '修改人',
-- 	 update_name STRING COMMENT '修改人名称'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店菜品信息主表') 
-- LIFECYCLE 36500;

