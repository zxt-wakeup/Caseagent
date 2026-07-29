--odps sql 
--********************************************************************--
--创建时间:2026-03-22 16:19:31
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
INSERT OVERWRITE TABLE alg_prd.ads_mbr_marketing_dy_product_info_alg_df PARTITION(ds)
SELECT
  poi_id,
  product_id,
  product_name,
  store_code,
  store_name,
  item_code,
  item_name,
  out_id,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  update_time,
  create_time,
  origin_amount,
  actual_amount,
  show_channel,
  use_date_type,
  day_duration,
  can_no_use_date,
  enable,
  days_of_week,
  holidays,
  date_list,
  holiday_dates,
  use_time_type,
  status,
  time_period,
  template_type,
  dish_code,
  dish_unicode,
  dish_show_name,
  ds
 FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '${bizdate}';


---
-- ---
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_mbr_marketing_dy_product_info_alg_df(
-- 	poi_id STRING COMMENT '抖音门店ID，和product_id是复合主键',
-- 	 product_id STRING COMMENT '抖音商品ID，和poi_id是复合主键',
-- 	 product_name STRING COMMENT '商品名称',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 item_code STRING COMMENT '菜品编码',
-- 	 item_name STRING COMMENT '菜品名称',
-- 	 out_id STRING COMMENT '商家平台券ID',
-- 	 sold_start_time DATETIME COMMENT '售卖开始时间',
-- 	 sold_ent_time DATETIME COMMENT '售卖结束时间',
-- 	 use_start_date DATETIME COMMENT '优惠券可用开始时间',
-- 	 use_end_date DATETIME COMMENT '优惠券可用结束时间',
-- 	 update_time DATETIME COMMENT '后续同步更新时间',
-- 	 create_time DATETIME COMMENT '首次同步更新时间',
-- 	 origin_amount DOUBLE COMMENT '划线价',
-- 	 actual_amount DOUBLE COMMENT '售价',
-- 	 show_channel STRING COMMENT '投放渠道：不限制；进直播间展示；废弃。不售卖,仅交易可见；...',
-- 	 use_date_type STRING COMMENT '优惠券可以核销使用日期类型：指定日期；指定天数',
-- 	 day_duration STRING COMMENT '优惠券购买后X天有效，use_date_type为“指定天数”时有效',
-- 	 can_no_use_date STRING COMMENT '优惠券不能核销使用日期原始数据',
-- 	 `enable` STRING COMMENT '优惠券不能核销使用日期开关，启用需要为true',
-- 	 days_of_week STRING COMMENT '优惠券周几不能核销使用',
-- 	 holidays STRING COMMENT '优惠券不能核销使用节假日',
-- 	 date_list STRING COMMENT '优惠券不能核销使用日期',
-- 	 holiday_dates STRING COMMENT '优惠券节假日不能核销使用具体日期，例如："holiday_dates":{"1":"2021.01.01-2021.01.03","7":"2021.10.01-2021.10.07"}',
-- 	 use_time_type STRING COMMENT '优惠券可以核销使用用时间类型：全天可用；仅指定时间可用',
-- 	 `status` STRING COMMENT '只存储“在线”的状态',
-- 	 time_period STRING COMMENT '优惠券每日可以核销使用时间段',
-- 	 template_type STRING COMMENT '优惠券类型：代金券；兑换券；满减券',
-- 	 dish_code STRING COMMENT '菜品长编码',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
-- 	 dish_show_name STRING COMMENT '菜品显示名称'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='抖音在线商品');