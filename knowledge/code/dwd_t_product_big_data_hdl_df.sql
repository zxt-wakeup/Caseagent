--@exclude_input=alg_prd.hpp_product_attribute_value
--@exclude_input=alg_prd.hpp_spu_info_recall
--odps sql 
--********************************************************************--
--创建时间:2024-12-05 16:25:19
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with  org_name  as 
(
     SELECT distinct  spu_id,product_owner_code,c.city_id ,city_name
     ,b.org_code ,org_name
                       from alg_prd.src_shuhai_t_product_storehouse_rel_df AS c
                       JOIN alg_prd.src_shuhai_t_org_info_df AS b
                           ON b.org_code = c.city_id 
                           AND b.level = 3 
                       and b.tenant_code="shsc"
                       AND b.ds = '${bizdate}' 
                       where c.tenant_code="shsc"
                           AND c.ds = '${bizdate}'
)

insert OVERWRITE TABLE alg_prd.dwd_t_product_big_data_hdl_df PARTITION (ds="${bizdate}")
    SELECT
  UUID() id,
  city_id city_code,
  city_name,
  case when product_type=1 then 'PURCHASE' 
  when product_type=2 then 'WAREHOUSE' end business_type,
  a.product_owner_code  spu_owner_code,
  a.product_owner_name spu_owner_name,
  a.spu_id spu_code,
  spu_name,
  manufacturer_name,
  manufacturer_address,
  manufacturer_tel,
  creator_id,
   create_time,
  last_modifier_id,
  last_modify_time,
  'system' creator,
  last_modifier,
 CURRENT_TIMESTAMP() expand1,
  " "  expand2,
   " " expand3,
   " " expand4,
  " "  expand5
 FROM alg_prd.hpp_spu_info_recall a 
 left join  
 (
     SELECT 
  spu_id,
  product_owner_code,
  max(case when  attribute_id='4' then value end)  manufacturer_name,
  max(case when attribute_id='111' THEN value END)  manufacturer_address,
   max(case when attribute_id='5' THEN value END)  manufacturer_tel
 FROM alg_prd.hpp_product_attribute_value
 WHERE ds = '${bizdate}'
 group by   spu_id,
  product_owner_code
--  and value_id='4'
 ) b 
 on a.spu_id=b.spu_id
 and a.product_owner_code=b.product_owner_code
 left join org_name
  on a.spu_id=org_name.spu_id
 and a.product_owner_code=org_name.product_owner_code
 WHERE ds = '${bizdate}' 
 and status=2

-- drop TABLE  alg_prd_dev.dwd_t_product_big_data_hdl_df

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_t_product_big_data_hdl_df  (
--   `id`  STRING COMMENT '主键',
--   `city_code`  STRING COMMENT '城市编码',
--   `city_name`  STRING COMMENT '城市名称',
--   `business_type`  STRING COMMENT '业务类型：WAREHOUSE-代仓，PURCHASE-代采',
--   `spu_owner_code`  STRING COMMENT '商品属主编码（品牌编码）',
--   `spu_owner_name`  STRING COMMENT '商品属主名称（品牌名称）',
--   `spu_code`  STRING COMMENT '物料编码',
--   `spu_name`  STRING COMMENT '物料名称',
--   `manufacturer_name`  STRING COMMENT '生产商/工厂名称',
--   `manufacturer_address`  STRING COMMENT '生产商地址',
--   `manufacturer_tel`  STRING COMMENT '生产商/工厂名称-联系方式',
--   `creator_id`  STRING COMMENT '    创建人(id)',
--   `create_time`  DATETIME COMMENT '创建时间',
--   `update_id`  STRING COMMENT '修改人Id',
--   `update_time`  DATETIME COMMENT '    修改时间',
--   `creator`  STRING COMMENT '创建人名称',
--   `update_name`  STRING COMMENT '修改人名称',
--   `expand1`  STRING COMMENT '扩展字段1',
--   `expand2`  STRING COMMENT '扩展字段2',
--   `expand3`  STRING COMMENT '扩展字段3',
--   `expand4`  STRING COMMENT '扩展字段4',
--   `expand5`  STRING COMMENT '扩展字段5'
-- ) PARTITIONED BY (ds STRING) 