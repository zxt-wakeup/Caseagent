--odps sql 
--********************************************************************--
--创建时间:2026-03-30 14:51:19
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--门店实时桌数
WITH  realtable as (
SELECT
  replace(substr(busi_date,1,10),'-','') as busi_date,
--   REPLACE(SUBSTR(busi_date,1,10),'-','')
  shop_id,
  store_code,
  store_name,
  busi_table_nums_qt

 FROM udi.ads_trd_real_assess_report_di
 WHERE pt = '${today}' 
 and replace(substr(busi_date,1,10),'-','') = '${today}'
)

 -- 门店
, store_data as (
select store_name,shop_id,store_code from 
argo_2.dwd_algo_material_recommend_check_df
where ds >= '${bizdate}11'
GROUP BY store_name,shop_id,store_code
)

-- 当日桌数预测

, fore as (
SELECT nvl(d.store_code,a.store_code) as store_code,
                 a.ds,
                 SUM(a.forecast_qty) AS forecast_qty
            FROM alg_prd.ads_forecast_table_evaluation_di a

             left join (   
                select * from argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) d 
                on a.store_code = d.store_old_code
            WHERE a.ds = '${today}'
            AND a.model = 'final' and forecast_qty>0 
            GROUP BY nvl(d.store_code, a.store_code), a.ds
)

, result as (
select a.store_name,a.shop_id,a.store_code,forecast_qty,busi_table_nums_qt
from store_data a
left join fore b on a.store_code = b.store_code
left join realtable c on a.shop_id = c.shop_id
)
INSERT OVERWRITE TABLE argo_2_dev.ads_argo_store_transfer_time_ratio_hf PARTITION(ds='${todayhh}')
select store_name,
        shop_id,
        store_code,
        forecast_qty,
        busi_table_nums_qt,
        greatest(1 - busi_table_nums_qt / forecast_qty, 0) as time_ratio
    from result
where forecast_qty is not null
;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_store_transfer_time_ratio_hf(
-- 	 store_name STRING COMMENT '门店名称',
--      shop_id STRING COMMENT '门店id',
--      store_code STRING COMMENT '门店编码',
--      forecast_qty STRING COMMENT '桌数预测',
--      busi_table_nums_qt STRING COMMENT '当日已售桌数',
--      time_ratio STRING COMMENT '时间系数'

-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店调拨时间系数');