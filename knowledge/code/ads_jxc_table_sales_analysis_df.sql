--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-27 16:42:53
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE argo_2.ads_jxc_table_sales_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    '${today}' AS version,
    pos_store_id,
    store_name,
    today_table_qty ,
    forecast_today_table_qty ,
    today_sales_deviation_rate,
    TO_JSON(named_struct(
        '历史同期平均桌数', history_avg_table_qty,
        '本时段后历史同期平均桌数', history_avg_table_qty_after)) history_table_analysis_data
FROM 
    argo_2.dwd_jxc_table_sales_deviation_analysis_df a 
INNER JOIN (
    select shop_id
    from argo_2.ads_algo_material_recommend_check_df
    WHERE ds=concat('${today}','11')
    GROUP BY shop_id
)b on a.pos_store_id=b.shop_id
WHERE ds='${todayhh}'
;

INSERT OVERWRITE TABLE argo_2_dev.ads_jxc_table_sales_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    version,pos_store_id,store_name,today_table_qty,
    forecast_today_table_qty,today_sales_deviation_rate,history_table_analysis_data
FROM argo_2.ads_jxc_table_sales_analysis_df
WHERE ds='${todayhh}'

-- drop table argo_2_dev.ads_jxc_table_sales_analysis_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_jxc_table_sales_analysis_df (
--     version STRING COMMENT '数据版本日期，格式yyyymmdd',
--     pos_store_id STRING COMMENT '门店ID',
--     store_name STRING COMMENT '门店名称',
--     today_table_qty STRING COMMENT '当日桌数',
--     forecast_today_table_qty STRING COMMENT '当日预测桌数',
--     today_sales_deviation_rate STRING COMMENT '销售偏差率（今日/历史平均）',
--     history_table_analysis_data STRING COMMENT '其他数据'
    
-- ) 
-- COMMENT '门店桌台销售偏差分析'
-- PARTITIONED BY (ds STRING COMMENT '业务日期分区，格式yyyymmdd，对应数据所属日期')
