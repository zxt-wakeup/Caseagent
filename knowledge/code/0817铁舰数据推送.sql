CREATE TABLE `scm_shop_material_purchase_sales` (
  `id` bigint(20) NOT NULL AUTO_INCREMENT,
  `shop_id` varchar(100) DEFAULT NULL COMMENT '门店id',
  `data_time` date DEFAULT NULL COMMENT '统计日期',
  `material_code` varchar(50) DEFAULT NULL COMMENT '物料编码',
  `material_name` varchar(255) DEFAULT NULL COMMENT '物料名称',
  `purchase_num` decimal(10,4) DEFAULT NULL COMMENT '进数量',
  `sales_num` decimal(10,4) DEFAULT NULL COMMENT '销数量',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_shopId_dataTIme_materialCode` (`shop_id`, `data_time`, `material_code`) BLOCK_SIZE 16384 LOCAL
) AUTO_INCREMENT = 1 DEFAULT CHARSET = utf8mb4 ROW_FORMAT = DYNAMIC COMPRESSION = 'zstd_1.3.8' REPLICA_NUM = 3 BLOCK_SIZE = 16384 USE_BLOOM_FILTER = FALSE TABLET_SIZE = 134217728 PCTFREE = 0 COMMENT = '物料每日销售数量统计';


CREATE TABLE alg_prd.ads_jxc_scm_shop_material_purchase_sales_df (
  shop_id STRING COMMENT '门店id',
  data_time DATETIME COMMENT '统计日期',
  material_code STRING COMMENT '物料编码',
  material_name STRING COMMENT '物料名称',
  purchase_num DOUBLE COMMENT '进数量',
  sales_num DOUBLE COMMENT '销数量',
  etl_time DATETIME COMMENT '创建时间'
)
COMMENT '物料每日销售数量统计'
PARTITIONED BY (ds STRING) -- 根据统计日期进行分区
STORED AS ALIORC; -- 使用ORC文件格式存储
