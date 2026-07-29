--@exclude_input=argo_2.src_argo_mid_store_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--@exclude_output=argo_2_dev.dwd_jxc_dish_sale_history_rate_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-24 14:38:13
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
-- table_bill_hi as (
--     SELECT shop_id,schedule_name
--         ,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd') order_ds
--         ,HOUR(from_unixtime(CAST(bill_time / 1000 AS BIGINT))) order_hour
--         ,bill_time,busi_table_num,hs
--     FROM (
--         select shop_id
--             ,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd') order_ds
--             ,HOUR(from_unixtime(CAST(bill_time / 1000 AS BIGINT))) order_hour
--             ,bill_time,busi_table_num,hs
--         from udi.src_jxc_pos_pro_table_bill_hi a 
--         WHERE hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd'),'00') AND schedule_name is not null
--     ) a
--     INNER JOIN (
--         SELECT shop_id,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd') order_ds,COUNT(distinct schedule_name) schedule_cnt
--         FROM udi.src_jxc_pos_pro_table_bill_hi
--         WHERE hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd'),'00') AND schedule_name is not null
--         GROUP BY shop_id,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd')
--         HAVING schedule_cnt=3
--     )b on a.shop_id = b.shop_id AND a.order_ds = b.order_ds
-- )
table_bill_hi as (
    select
        id,shop_id,order_id
        ,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd') order_ds
        ,HOUR(from_unixtime(CAST(bill_time / 1000 AS BIGINT))) order_hour
        ,bill_time,busi_table_num,min(hs) as hs
    from udi.src_jxc_pos_pro_table_bill_hi a 
    INNER JOIN (
        SELECT pos_store_id
        FROM argo_2.ads_algo_gyl_base_organization_day_df a 
        INNER JOIN argo_2.src_argo_mid_store_df b ON a.store_name = b.store_name
        where a.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            and b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
    )b ON a.shop_id = b.pos_store_id
    WHERE hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd'),'00') 
    GROUP BY id,shop_id,bill_time,busi_table_num,order_id
)
,history_sales as (
    SELECT 
        a.shop_id,b.date_attribute,AVG(table_qty) table_qty
    FROM (
        SELECT shop_id,order_ds,sum(busi_table_num) table_qty
        FROM 
            table_bill_hi
        WHERE 
            hs<concat('${today}','00')
            AND order_ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
            AND order_ds<'${today}'
            AND order_hour>= 8
            AND order_hour < '${hour}'
        group by shop_id,order_ds
    )a 
    LEFT JOIN ( 
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    )b ON a.order_ds = b.use_date
    GROUP BY a.shop_id,b.date_attribute
)
,today_sales as (
    SELECT 
        a.shop_id,c.store_name,b.date_attribute,order_ds,SUM(busi_table_num) table_qty
    FROM (
        SELECT shop_id,order_ds,busi_table_num
        FROM 
            table_bill_hi
        WHERE hs>=concat('${today}','08')
            AND order_ds= '${today}'
            AND order_hour >= 8
            AND order_hour < '${hour}'
    )a 
    LEFT JOIN ( 
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    )b ON a.order_ds = b.use_date
    INNER JOIN (
        SELECT  
            pos_store_id,store_name
        FROM  argo_2.ads_algo_gyl_base_organization_day_df
        WHERE  ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    )c ON a.shop_id = c.pos_store_id
    GROUP BY a.shop_id,c.store_name,b.date_attribute,order_ds
)

,deviation_analysis as (
    SELECT 
        a.shop_id AS shop_id
        ,a.store_name AS store_name
        ,a.order_ds 
        ,a.date_attribute AS date_attribute
        ,a.table_qty AS today_table_qty
        ,COALESCE(b.table_qty, 0) AS history_avg_table_qty
        ,ROUND(a.table_qty / b.table_qty, 4) AS today_sales_deviation_rate
        ,ROUND((a.table_qty - b.table_qty) / b.table_qty, 4) AS today_sales_growth_rate
    FROM today_sales a 
    LEFT JOIN history_sales b ON a.shop_id = b.shop_id  AND a.date_attribute = b.date_attribute
)

,forecast as (
    SELECT 
        a.shop_id
        ,a.store_name
        ,a.order_ds 
        ,a.date_attribute
        ,a.today_table_qty
        ,a.history_avg_table_qty
        ,a.today_sales_deviation_rate
        ,a.today_sales_growth_rate
        ,b.table_qty AS history_avg_table_qty_after
        ,a.today_sales_deviation_rate*b.table_qty AS forecast_table_after_hour_quantity
        ,a.today_table_qty + a.today_sales_deviation_rate*b.table_qty AS forecast_today_table_qty
    FROM deviation_analysis a 
    LEFT JOIN (
        SELECT 
            a.shop_id,b.date_attribute,AVG(table_qty) table_qty
        FROM (
            SELECT shop_id,order_ds,sum(busi_table_num) table_qty
            FROM table_bill_hi
            WHERE 
                hs<concat('${today}','00')
                AND order_ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                AND order_ds<'${today}'
                AND (order_hour>= '${hour}' OR  order_hour< '8')
            group by shop_id,order_ds
        )a 
        LEFT JOIN ( 
            SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
            FROM argo_2.ads_alg_ieos_marketing_calendar_df
            WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
        )b ON a.order_ds = b.use_date
        GROUP BY a.shop_id,b.date_attribute
    )b ON a.shop_id = b.shop_id AND a.date_attribute = b.date_attribute
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_table_sales_deviation_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    shop_id
    ,store_name
    ,order_ds
    ,date_attribute
    ,today_table_qty
    ,history_avg_table_qty
    ,today_sales_deviation_rate
    ,today_sales_growth_rate
    ,history_avg_table_qty_after
    ,forecast_table_after_hour_quantity
    ,forecast_today_table_qty
    ,GETDATE() as etl_time
FROM forecast
;

-- SELECT *
-- FROM argo_2_dev.dwd_jxc_table_sales_deviation_analysis_df
-- WHERE ds = '2026012915'


-- DROP TABLE argo_2_dev.dwd_jxc_table_sales_deviation_analysis_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_table_sales_deviation_analysis_df (
--     pos_store_id               STRING COMMENT '门店ID',
--     store_name                 STRING COMMENT '门店名称',
--     adb_date                   STRING COMMENT '业务日期',
--     date_attribute             STRING COMMENT '日期属性（高峰/低峰）',
--     today_table_qty            STRING COMMENT '今日桌数',
--     history_avg_table_qty      STRING COMMENT '历史同期平均桌数',
--     today_sales_deviation_rate       STRING COMMENT '销售偏差率（今日/历史平均）',
--     today_sales_growth_rate          STRING COMMENT '销售增长率（(今日-历史)/历史）',
--     history_avg_table_qty_after STRING COMMENT '本时段后历史同期平均桌数',
--     forecast_table_after_hour_quantity STRING COMMENT '本时段后预测桌数',
--     forecast_today_table_qty         STRING COMMENT '预测桌数',
--     etl_time                   DATETIME COMMENT 'ETL处理时间'
-- )
-- COMMENT '进销存-桌数偏差分析表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')




