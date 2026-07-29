--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_output=argo_2_dev.dwd_jxc_material_sales_deviation_forecast_df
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
history as (
    SELECT 
        shop_id,material_code,date_attribute,material_unit,material_unit_code
        ,max(shop_name) shop_name
        ,max(material_name) material_name
        ,avg(change_amount) AS change_amount
    FROM 
    (
        SELECT 
            shop_id,material_code,change_date,material_unit,material_unit_code
            ,max(shop_name) shop_name
            ,max(material_name) material_name
            ,abs(sum(change_amount)) AS change_amount
        FROM (
            SELECT shop_id,shop_name,material_code,material_name,change_amount,change_type,change_time
                ,TO_CHAR(create_time,'yyyymmdd') AS change_date,surplus_available_stock,material_unit,material_unit_code
            FROM 
                udi.src_chain_scm_material_change_record_hi
            WHERE change_type = 'REDUCE_SALE'
                AND ds >=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                AND ds < '${today}'
                AND TO_CHAR(change_time,'yyyymmdd')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                AND TO_CHAR(change_time,'yyyymmdd')<'${today}'
                AND HOUR(change_time) >= 8
                AND HOUR(change_time) < '${hour}'
        )a 
        GROUP BY shop_id,material_code,change_date,material_unit,material_unit_code
    )t1 
    LEFT JOIN ( 
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    )t2 ON t1.change_date = t2.use_date
    GROUP BY shop_id,material_code,date_attribute,material_unit,material_unit_code
)

,today as (
    SELECT 
        shop_id,material_code,date_attribute,material_unit,material_unit_code
        ,max(shop_name) shop_name
        ,max(material_name) material_name
        ,avg(change_amount) AS change_amount
    FROM 
    (
        SELECT 
            shop_id,material_code,change_date,material_unit,material_unit_code
            ,max(shop_name) shop_name
            ,max(material_name) material_name
            ,abs(sum(change_amount)) AS change_amount
        FROM (
            SELECT shop_id,shop_name,material_code,material_name,change_amount,change_type,change_time
                ,TO_CHAR(create_time,'yyyymmdd') AS change_date,material_unit,material_unit_code
            FROM 
                udi.src_chain_scm_material_change_record_hi
            WHERE change_type = 'REDUCE_SALE'
                AND ds = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                AND TO_CHAR(change_time,'yyyymmdd')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                AND HOUR(change_time) >= 8
                AND HOUR(change_time) < '${hour}'
        )a 
        GROUP BY shop_id,material_code,change_date,material_unit,material_unit_code
    )t1 
    LEFT JOIN ( 
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    )t2 ON t1.change_date = t2.use_date
    GROUP BY shop_id,material_code,date_attribute,material_unit,material_unit_code
)
,today_sales_ratio as (
    SELECT 
        a.shop_id AS shop_id
        ,a.shop_name AS shop_name
        ,a.material_code AS material_code
        ,a.material_name AS material_name
        ,a.date_attribute AS date_attribute
        ,a.change_amount AS today_sales_quantity
        ,a.material_unit,a.material_unit_code
        ,COALESCE(b.change_amount, 0) AS history_avg_sales_quantity
        ,ROUND(a.change_amount / b.change_amount, 4) today_sales_ratio
        ,ROUND(a.change_amount - b.change_amount, 4)/ b.change_amount today_sales_growth_rate    
    FROM today a 
    INNER JOIN history b ON a.shop_id = b.shop_id 
        AND a.material_code = b.material_code 
        AND a.date_attribute = b.date_attribute
)
,forecast_sales as (
    SELECT 
        t1.shop_id
        ,t1.shop_name
        ,t1.material_code
        ,t1.material_name
        ,t1.date_attribute
        ,t1.material_unit,t1.material_unit_code
        ,t1.today_sales_quantity
        ,t1.history_avg_sales_quantity
        ,nvl(t2.change_amount,0) AS  history_avg_sales_quantity_after
        ,COALESCE(t1.today_sales_ratio, 1) AS today_sales_ratio
        ,COALESCE(t1.today_sales_growth_rate, 0) AS today_sales_growth_rate
        ,nvl(t2.change_amount,0)  * COALESCE(t1.today_sales_ratio, 1) AS forecast_sales_after_hour_quantity
        ,t1.today_sales_quantity + nvl(t2.change_amount,0)  * COALESCE(t1.today_sales_ratio, 1) AS forecast_today_sales_quantity
    FROM 
        today_sales_ratio t1 
    LEFT JOIN (
            SELECT 
                shop_id,material_code,date_attribute,material_unit,material_unit_code
                ,max(shop_name) shop_name
                ,max(material_name) material_name
                ,avg(change_amount) AS change_amount
            FROM 
            (
                SELECT 
                    shop_id,material_code,change_date,material_unit,material_unit_code
                    ,max(shop_name) shop_name
                    ,max(material_name) material_name
                    ,abs(sum(change_amount)) AS change_amount
                FROM (
                    SELECT shop_id,shop_name,material_code,material_name,change_amount,change_type,change_time
                        ,TO_CHAR(create_time,'yyyymmdd') AS change_date,material_unit,material_unit_code
                    FROM 
                        udi.src_chain_scm_material_change_record_hi
                    WHERE change_type = 'REDUCE_SALE'
                        AND ds >=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                        AND ds < '${today}'
                        AND TO_CHAR(change_time,'yyyymmdd')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                        AND TO_CHAR(change_time,'yyyymmdd')<'${today}'
                        AND HOUR(change_time) >= '${hour}'
                )a 
                GROUP BY shop_id,material_code,change_date,material_unit,material_unit_code
            )t1 
            LEFT JOIN ( 
                SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
                FROM argo_2.ads_alg_ieos_marketing_calendar_df
                WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
            )t2 ON t1.change_date = t2.use_date
            GROUP BY shop_id,material_code,date_attribute,material_unit,material_unit_code
        ) t2 ON t1.shop_id = t2.shop_id and t1.material_code = t2.material_code and t1.date_attribute = t2.date_attribute
)
,surplus_available_stock as (
    SELECT 
        shop_id,material_code,surplus_available_stock
    FROM (
        SELECT shop_id,shop_name,material_code,material_name,surplus_available_stock
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
        FROM 
            udi.src_chain_scm_material_change_record_hi
        WHERE change_type = 'REDUCE_SALE'
            AND ds = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
            AND TO_CHAR(change_time,'yyyymmdd')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
            AND HOUR(change_time) >= 8
            AND HOUR(change_time) < '${hour}'
    )a WHERE rn = 1
)


INSERT OVERWRITE TABLE argo_2.dwd_jxc_material_sales_deviation_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    a.shop_id
    ,shop_name
    ,a.material_code
    ,material_name
    ,date_attribute
    ,material_unit,material_unit_code
    ,today_sales_quantity
    ,history_avg_sales_quantity
    ,history_avg_sales_quantity_after
    ,today_sales_ratio
    ,today_sales_growth_rate
    ,forecast_sales_after_hour_quantity
    ,forecast_today_sales_quantity
    ,surplus_available_stock
    ,(forecast_sales_after_hour_quantity - surplus_available_stock) as sales_gap
    ,GETDATE() as etl_time
FROM forecast_sales a 
LEFT JOIN surplus_available_stock b ON a.shop_id = b.shop_id and a.material_code = b.material_code
;

-- DROP TABLE dwd_jxc_material_sales_deviation_analysis_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_material_sales_deviation_analysis_df (
--     pos_store_id                 STRING COMMENT '门店ID',
--     shop_name                    STRING COMMENT '门店名称',
--     material_code                STRING COMMENT '物料编码',
--     material_name                STRING COMMENT '物料名称',
--     date_attribute               STRING COMMENT '日期属性（高峰/低峰）',
--     material_unit                STRING COMMENT '物料单位',
--     material_unit_code           STRING COMMENT '物料单位编码',
--     today_sales_quantity         STRING COMMENT '今日本时段前销售额',
--     history_avg_sales_quantity   STRING COMMENT '历史高低峰平均销售量',
--     history_avg_sales_quantity_after  STRING COMMENT '历史同期本时段后销售额',
--     today_sales_ratio                  STRING COMMENT '销售比例（今日/历史）',
--     today_sales_growth_rate            STRING COMMENT '销售增长率（(今日-历史)/历史）',
--     forecast_sales_after_hour_quantity STRING COMMENT '预测本时段后销售额',
--     forecast_today_sales_quantity      STRING COMMENT '预测今日销售额',
--     surplus_available_stock      STRING COMMENT '剩余可用库存',
--     sales_gap                    STRING COMMENT '销售缺口',
--     etl_time                     DATETIME COMMENT 'ETL处理时间'
-- )
-- COMMENT '进销存-物料销售偏差分析与预测表（基于历史同期销售比例预测未来时段销售额）'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')
