--odps sql 
--********************************************************************--
--创建时间:2025-12-13 12:59:04
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select * 
from alg_prd.ods_forecast_sale_table_basedata_di
where ds = '${bizdate}';

SELECT *
FROM alg_prd.dws_forecast_table_result_di a
where ds = '${bizdate}'

SELECT *
FROM uds.ads_trd_assess_daily_report_mi
WHERE ms = '202512'



WITH details AS (
    SELECT a.store_code,
         a.busi_date AS ds,
         buss_income_total/real_qty buss_income_table_avg,
         b.week_day,
         b.date_attribute,
         b.sales_blacklist,
         ROW_NUMBER() OVER(PARTITION BY a.store_code, b.week_day ORDER BY b.use_date DESC) AS rn
    FROM alg_prd.ods_forecast_sale_table_basedata_di a
    LEFT JOIN (
        SELECT 
            TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day
            ,date_attribute
            ,sales_blacklist
        FROM 
            alg_prd.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    )b ON b.use_date = a.ds
   WHERE a.time_region = 'night' and store_code='100644'
     AND a.ds BETWEEN '20251026' and '20251125'
)
,income as (
    select store_code,date_attribute,AVG(buss_income_table_avg) buss_income_table_avg
    from details
    WHERE rn <= 2
    GROUP BY store_code,date_attribute
)
,forecast as (
    SELECT store_code,forecast_date,date_attribute,sum(forecast_qty) forecast_qty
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
    where ds = '20251126'
        and store_code='100644'
    group by store_code,forecast_date,date_attribute
)

SELECT a.*, b.forecast_qty, forecast_date, a.buss_income_table_avg * b.forecast_qty as buss_income
FROM income a 
LEFT JOIN forecast b on a.store_code = b.store_code AND a.date_attribute = b.date_attribute


SELECT 
    a.store_code,
    a.ds,a.forecast_qty,a.real_qty,
    b.buss_income_total, b.real_qty
FROM 
(
    SELECT a.store_code,
            a.ds,
            SUM(a.forecast_qty) AS forecast_qty,
            SUM(a.real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di a
    WHERE ds BETWEEN  '20251126' and '20251211'
            and store_code='100644'  and model_name='final'
    GROUP BY a.store_code,a.ds
)a 
LEFT JOIN (
    select store_code,ds,
        sum(buss_income_total) buss_income_total,
        sum(real_qty) real_qty
    FROM alg_prd.ods_forecast_sale_table_basedata_di
    WHERE ds BETWEEN  '20251126' and '20251211' 
        and store_code='100644'
    GROUP BY store_code,ds
)b on a.store_code = b.store_code and a.ds = b.ds



select * 
from alg_prd.ods_forecast_sale_table_basedata_di
where ds = '${bizdate}';

SELECT *
FROM alg_prd.ads_forecast_table_evaluation_di a
where ds = '20251126' and store_code='100644'



CREATE TABLE IF NOT EXISTS ads_forecast_buss_income_di(
	store_code STRING COMMENT '门店编码',
    forecast_date STRING COMMENT '预测日',
    forecast_buss_income DOUBLE COMMENT '预测营业收入'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='营业收入预测数据模型输出');