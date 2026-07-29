--odps sql 
--********************************************************************--
--创建时间:2023-07-13 16:08:53
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table udi.src_sap_inventory_mard_hi;
drop table udi_dev.src_sap_inventory_mard_hi;
CREATE TABLE IF NOT EXISTS udi_dev.src_sap_inventory_mard_hi(
	mandt STRING COMMENT '集团',
	matnr STRING COMMENT '物料编码',
	werks STRING COMMENT '工厂',
	LGORT STRING COMMENT '库存地点',
	PSTAT STRING COMMENT '维护状态',	
	lvorm STRING COMMENT '在库存地点级标记要删除的物料',
	labst DOUBLE COMMENT '非限制使用的估价的库存 '
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料的实时库存数据MARD');



CREATE TABLE `scm_stock_large_market` (
  `id` bigint(11) NOT NULL AUTO_INCREMENT COMMENT '主键',
  `` varchar(200) DEFAULT NULL COMMENT '',
  `` varchar(200) DEFAULT NULL COMMENT '',
  `` varchar(100) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(255) DEFAULT NULL COMMENT '',
  `` varchar(100) DEFAULT NULL COMMENT '',
  `` varchar(100) DEFAULT NULL COMMENT '',
  `` varchar(100) DEFAULT NULL COMMENT '',
  `` varchar(100) DEFAULT NULL COMMENT '',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `index_shop_id` (`shop_id`) BLOCK_SIZE 16384 LOCAL
) AUTO_INCREMENT = 1 DEFAULT CHARSET = utf8mb4 ROW_FORMAT = DYNAMIC COMPRESSION = 'zstd_1.3.8' REPLICA_NUM = 3 BLOCK_SIZE = 16384 USE_BLOOM_FILTER = FALSE TABLET_SIZE = 134217728 PCTFREE = 0 COMMENT = '大盘任务门店物料表';

https://haidilao.feishu.cn/sheets/OSOqsm7nHhmB8ntyGzPc1oKJnef


CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_ixc_scm_stock_large_market_hi(
	material_code STRING COMMENT '物料code',
	material_name STRING COMMENT '物料名称',
	shop_id STRING COMMENT 'shopId',
	sap_shop_code STRING COMMENT 'sap门店编码',
	shop_name STRING COMMENT '门店名称',
	province_code STRING COMMENT '省份code',
	province_name STRING COMMENT '省份名称',
	city_code STRING COMMENT '城市code',
	city_name STRING COMMENT '城市名称',
	own_category_id STRING COMMENT '自定义二级分类id',
	own_category_name STRING COMMENT '自定义二级分类名称',
	own_category_parent_id STRING COMMENT '自定义一级分类id',
	own_category_parent_name STRING COMMENT '自定义一级分类名称'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='大盘任务门店物料表');



SELECT UUID() AS id
      ,t.material_code
      ,m.material_name
      ,st.shop_id
      ,t.sap_store_code AS sap_shop_code
      ,st.store_name AS shop_name ----'门店名称',
      ,st.pro_id AS province_code --省份code',
      ,st.province_name --省份名称',
      ,st.area_city_id AS city_code --城市code',
      ,st.city_name --城市名称',
      ,m.category_id AS own_category_id --自定义二级分类id',
      ,m.category_name AS own_category_name --自定义二级分类名称',
      ,m.parent_category_id AS own_category_parent_id --自定义一级分类id',
      ,m.parent_category_name AS own_category_parent_name --自定义一级分类名称',
FROM (
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi.src_sap_inventory_mard_hi 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND WERKS = LGORT --"WERKS=LGORT，是有效数据 展示的时候需要过滤，同步SAP的时候也需要过滤（目前DataX同步已经处理）"
        AND LVORM = ''      --"LVORM=‘’，表示非冻结物料，是有效数据 展示的时候需要过滤，同步SAP的时候也需要过滤（可以考虑用这个字段定时清海豹库存表）"
        AND LABST = 0       --"LABST=0，可以盘0或者直接不盘 前端要考虑支持筛选或者过滤，这部分物料正常店里就不应该有，并且盘了也没用
)t
LEFT JOIN (SELECT material_code
                 ,material_name
                 ,parent_category_id
                 ,parent_category_name
                 ,category_id
                 ,category_name
           FROM alg_prd.ads_jxc_material_grading_df
           WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
            ) AS m
       ON t.material_code = m.material_code
LEFT JOIN (SELECT sap_store_id
                 ,pos_store_id AS shop_id
                 ,store_name
                 ,store_code
                 ,pro_id
                 ,province_name
                 ,area_city_id
                 ,city_name
             FROM cmdm.dim_pub_store_basic
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) AS st
      ON t.sap_store_code = st.sap_store_id
WHERE st.shop_id IS NOT NULL
;





select *
from alg_prd.dwd_algo_ikms_material_inventory_df
where ds = 20230714
;


select *
from alg_prd.dwd_seal_stock_scm_inventory_df
where ds >= 20230713
  AND shop_name = '北京二十七店'
  AND material_code = '3714315'
;

