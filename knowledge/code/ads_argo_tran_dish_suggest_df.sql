--odps sql 
--********************************************************************--
--创建时间:2026-05-07 20:03:22
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table1 as (
SELECT
  pos_store_id,
  a.store_code,
  a.store_name,
  forecast_date,
  hh,
  sum_dish_sales_hh,
  avg_dish_tran,
  tran_num,
  b.serving_standard_seconds,
  tran_num * serving_standard_seconds AS total_hours
 FROM argo_2.ads_argo_pass_dish_pallet_num_df a 
 left join (

            SELECT
            id,
            store_code,
            store_name,
            serving_standard_seconds,
            last_import_batch_no,
            create_time,
            update_time,
            create_by,
            update_by,
            ds
            FROM argo_2.src_t_dish_prepare_serving_config
            WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_serving_config')
            and store_name in ('北京七十二店','北京八十三店','北京八十二店')
 ) b
 ON a.store_code = b.store_code
 WHERE a.ds = MAX_PT('argo_2.ads_argo_pass_dish_pallet_num_df') 
 and a.store_name in ('北京七十二店','北京八十三店','北京八十二店')
)
INSERT OVERWRITE TABLE argo_2.ads_argo_tran_dish_suggest_df PARTITION(ds='${today}')
select   pos_store_id,
        store_code,
        store_name,
        forecast_date,
        hh,
        sum_dish_sales_hh,
        tran_num,
        cast(serving_standard_seconds as double) as serving_standard_seconds,
        cast(total_hours as double) as total_hours
from table1 
 ;


--  CREATE TABLE IF NOT EXISTS argo_2.ads_argo_tran_dish_suggest_df(
-- 	pos_store_id STRING COMMENT 'POS系统门店ID，门店唯一标识',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 forecast_date STRING COMMENT '预测日期',
-- 	 hh INT COMMENT '小时，取值范围通常为0-23',
-- 	 sum_dish_sales_hh DOUBLE COMMENT '菜品小时预测销量',
-- 	 tran_num DOUBLE COMMENT '小时上菜托盘数',
-- 	 serving_standard_seconds DOUBLE COMMENT '上菜标准工时',
--      total_hours double COMMENT '小时上菜原始预测工时'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='小时上菜原始预测工时计算');

