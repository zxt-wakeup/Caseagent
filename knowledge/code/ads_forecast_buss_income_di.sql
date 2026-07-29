--odps sql 
--********************************************************************--
--创建时间:2025-12-15 10:32:20
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH details AS (
    SELECT a.store_code,
         a.busi_date AS ds,
         time_region,
         buss_income_total/real_qty buss_income_table_avg,
         b.week_day,
         b.date_attribute,
         b.sales_blacklist,
         ROW_NUMBER() OVER(PARTITION BY a.store_code, b.week_day ORDER BY b.use_date DESC) AS rn
    FROM alg_prd.ods_forecast_sale_table_basedata_di a
    INNER JOIN (
        SELECT 
            TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day
            ,date_attribute
            ,sales_blacklist
        FROM 
            alg_prd.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df') AND nvl(sales_blacklist,0)=0 
    )b ON b.use_date = a.ds
   WHERE  a.ds >= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 50), 'yyyymmdd')
        AND a.ds <= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 1), 'yyyymmdd')
        --and store_code='100644'
)
,income as (
    select time_region,store_code,date_attribute,AVG(buss_income_table_avg) buss_income_table_avg
    from details
    WHERE rn <= 2
    GROUP BY time_region,store_code,date_attribute
)
,forecast as (
    SELECT store_code,forecast_date,time_region,date_attribute,sum(forecast_qty) forecast_qty
    FROM alg_prd.dws_forecast_table_result_di a
    LEFT JOIN (
        SELECT 
            TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day
            ,date_attribute
            ,sales_blacklist
        FROM 
            alg_prd.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    )b ON b.use_date = a.forecast_date
    where ds = '${bizdate}' --and store_code='100644'
    group by store_code,forecast_date,time_region,date_attribute
)

INSERT OVERWRITE TABLE alg_prd.ads_forecast_buss_income_di PARTITION (ds)
SELECT a.store_code, b.forecast_date, a.time_region
    ,a.buss_income_table_avg * b.forecast_qty as buss_income
    ,b.forecast_date as ds
FROM income a 
INNER JOIN forecast b on a.store_code = b.store_code AND a.date_attribute = b.date_attribute AND a.time_region = b.time_region


-- DROP TABLE IF EXISTS ads_forecast_buss_income_di;
-- CREATE TABLE IF NOT EXISTS ads_forecast_buss_income_di(
-- 	store_code STRING COMMENT '门店编码',
--     forecast_date STRING COMMENT '预测日',
--     time_region STRING COMMENT '开台时段',
--     forecast_buss_income DOUBLE COMMENT '预测营业收入'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='营业收入预测数据模型输出');