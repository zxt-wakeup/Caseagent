--odps sql 
--********************************************************************--
--创建时间:2025-08-20 19:45:33
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


-- set odps.sql.type.system.odps2=true;

-- -- 创建表
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dws_mbr_belong_df_alg(
--     mbr_id STRING COMMENT '会员ID',
--     busi_date STRING COMMENT '计算时间',
--     belong_store_code STRING COMMENT '归属门店ID',
--     belong_city_name STRING COMMENT '归属门店所在城市',
--     belong_province_name STRING COMMENT '归属门店所在省份',
--     bill_cou STRING COMMENT '归属门店的消费次数',
--     last_bill_time STRING COMMENT '在归属门店最近一次消费时间',
--     belong_store_name STRING COMMENT '归属门店名称'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='会员归属门店表')
-- LIFECYCLE 60
-- ;

INSERT OVERWRITE TABLE alg_prd.dws_mbr_belong_df_alg PARTITION(ds)
SELECT
  mbr_id,
  busi_date,
  belong_store_code,
  belong_city_name,
  belong_province_name,
  bill_cou,
  last_bill_time,
  belong_store_name,
  ds
 FROM edw_prd.dws_mbr_belong_df
 WHERE ds = '${bizdate}' ;

