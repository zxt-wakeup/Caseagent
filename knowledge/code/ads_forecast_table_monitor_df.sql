--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-21 17:28:47
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH tb2 AS 
(
    SELECT  a.store_code
            ,store_name
            ,a.data_time AS data_time
            ,SUM(a.forecast_qty) AS forecast_qty --预测
            ,SUM(a.real_qty) AS real_qty --实际
            ,SUM(IF(a.forecast_qty > a.real_qty,a.forecast_qty - a.real_qty,0)) / SUM(real_qty) AS pdr --正向偏差率
            ,SUM(IF(a.forecast_qty < a.real_qty,a.real_qty - a.forecast_qty,0)) / SUM(real_qty) AS ndr --负向偏差率
            ,SUM(ABS(a.real_qty - a.forecast_qty)) / SUM(real_qty) AS ddr --偏差率
            ,SUM(
                IF(a.forecast_qty - a.real_qty > 5 AND (a.forecast_qty - a.real_qty) / a.real_qty > 0.2,1,0)
            ) / COUNT(1) AS a
            ,SUM(
                IF(a.real_qty - a.forecast_qty > 5 AND (a.real_qty - a.forecast_qty) / a.real_qty > 0.2,1,0)
            ) / COUNT(1) AS b
            ,SUM(
                IF(ABS(a.real_qty - a.forecast_qty) > 5
                AND     ABS(a.real_qty - a.forecast_qty) / a.real_qty > 0.2,1,0)
            ) / COUNT(1) AS c
            ,'lg' AS lg
    FROM    (
                SELECT  store_code
                        ,data_time
                        ,calc_date_t
                        ,SUM(forecast_qty) AS forecast_qty
                        ,SUM(real_qty) AS real_qty
                FROM    alg_prd.ads_forecast_table_evaluation_all_di
                WHERE   model = 'final'
                AND     calc_date_t = 1 --t+1 今天预测明天
                AND     ds = '${bizdate-1}'
                GROUP BY store_code
                         ,data_time
                         ,calc_date_t
            ) a
    INNER JOIN uds.ads_pub_store_basic_df b
    ON      a.store_code = b.store_code
    AND     b.ds = MAX_PT('uds.ads_pub_store_basic_df')
    GROUP BY a.data_time
             ,store_name
             ,a.store_code
),
valid_stores AS (
    SELECT 
        t1.pos_store_id,
        t1.store_name
    FROM (
        SELECT DISTINCT pos_store_id, store_name,store_old_code,store_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) t1
    INNER JOIN (
        SELECT store_name
        FROM argo_2.src_feishu_argo_mid_store_df
        WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
          AND flag = '是'
    ) t2 ON t1.store_name = t2.store_name
    GROUP BY  t1.pos_store_id,
        t1.store_name
)
INSERT OVERWRITE TABLE argo_2.ads_forecast_table_monitor_df PARTITION(ds='${bizdate-1}')
SELECT  tb2.data_time
        ,valid_stores.pos_store_id as store_code
        ,tb2.store_name
        ,tb2.forecast_qty
        ,tb2.real_qty
        ,tb2.pdr * 100 AS pdr
        ,tb2.ndr * 100 AS ndr
        ,tb2.ddr * 100 AS ddr
        ,if(ddr>0.15,1,0) as Warning
        ,'${bizdate}' AS calc_date
        ,CAST(NUll as STRING) AS band
FROM    tb2 INNER JOIN valid_stores ON tb2.store_name = valid_stores.store_name
-- CREATE TABLE IF NOT EXISTS argo_2.ads_forecast_table_monitor_df(
-- 	data_time datetime COMMENT '统计日期',
--     store_code STRING COMMENT '门店ID',
--     store_name STRING  COMMENT '店铺名称' ,
-- 	 forecast_qty double COMMENT '预测数量',
-- 	 real_qty double COMMENT '实际数量',
-- 	 pdr double COMMENT '正向偏差率',
-- 	 ndr double COMMENT '负向偏差率',
-- 	 ddr double COMMENT '绝对值偏差率',
--      Warning INT COMMENT '是否告警'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_桌数预测监控');
-- ALTER TABLE argo_2.ads_forecast_table_monitor_df 
-- ADD COLUMNS (
--     calc_date STRING COMMENT '统计日期'
-- );


