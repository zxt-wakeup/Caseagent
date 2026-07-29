--odps sql 
--********************************************************************--
--创建时间:2026-04-14 19:34:54
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base as (
    SELECT store_code,time_region as class,forecast_date,forecast_qty as model_catboost_qty
    FROM alg_prd.dwd_forecast_table_model_di
    WHERE ds = '${bizdate}' and source='holiday_cat_v1'
)
,real as (
    SELECT ds,store_code,time_region as class,real_qty,forecast_qty baseline_qty
    FROM alg_prd.ads_forecast_table_evaluation_di a 
    where ds>=${bizdate}
    AND model='final' and real_qty>0
),
holiday as (
    SELECT store_code,time_region as class,forecast_date,forecast_qty as model_holiday_qty
    FROM alg_prd.dwd_forecast_table_model_di
    WHERE ds = '${bizdate}' and source='holiday'
)

SELECT 
    a.store_code,a.class,a.forecast_date,b.real_qty,
    a.model_catboost_qty,b.baseline_qty,c.model_holiday_qty
FROM base a 
INNER JOIN real b ON a.store_code = b.store_code and a.class=b.class and a.forecast_date=b.ds
INNER JOIN holiday c ON a.store_code = c.store_code and a.class=c.class and a.forecast_date=c.forecast_date


WITH base as (
    SELECT store_code,time_region as class,forecast_date,forecast_qty as model_catboost_qty
    FROM alg_prd.dwd_forecast_table_model_di
    WHERE ds = '${bizdate}' and source='holiday_cat_v1' and store_code='136086'
)
,real as (
    SELECT ds,store_code,time_region as class,real_qty,forecast_qty baseline_qty
    FROM alg_prd.ads_forecast_table_evaluation_di a 
    where ds>=20260403
    AND model='final' and store_code='136086'
),
holiday as (
    SELECT store_code,time_region as class,forecast_date,forecast_qty as model_holiday_qty
    FROM alg_prd.dwd_forecast_table_model_di
    WHERE ds = '{bizdate}' and source='holiday'
)
,store as (
    SELECT *
    FROM  cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
        and store_name like '%亲子餐厅%'
)
SELECT 
    a.store_code,a.class,a.forecast_date,b.real_qty,
    a.model_catboost_qty,b.baseline_qty,c.model_holiday_qty,
    d.store_name
FROM base a 
INNER JOIN real b ON a.store_code = b.store_code and a.class=b.class and a.forecast_date=b.ds
INNER JOIN holiday c ON a.store_code = c.store_code and a.class=c.class and a.forecast_date=c.forecast_date
INNER JOIN store d ON  a.store_code = d.store_code


SELECT count(DISTINCT a.store_code)
FROM (
    select store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    where ds='20250501'
    AND model='final' and calc_date_t=1 and real_qty>0
    GROUP BY store_code,data_time,calc_date_t
) a 
INNER JOIN (
    SELECT store_code
    FROM uds.ads_pub_store_basic_df
    WHERE ds = MAX_PT('uds.ads_pub_store_basic_df')
)b ON a.store_code=b.store_code


SELECT SUM(ABS(a.real_qty - a.forecast_qty)) / SUM(real_qty) AS ddr
FROM (
    select store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    where ds='20250601'
    AND model='final' and calc_date_t=1 and real_qty>0
    GROUP BY store_code,data_time,calc_date_t
) a 
INNER JOIN (
    SELECT store_code
    FROM uds.ads_pub_store_basic_df
    WHERE ds = MAX_PT('uds.ads_pub_store_basic_df')
)b ON a.store_code=b.store_code


WITH base as (
    SELECT store_code,time_region as class,forecast_date,forecast_qty as model_catboost_qty
    FROM alg_prd_dev.dwd_forecast_table_model_di
    WHERE ds = '{bizdate}' and source='holiday_cat_v1_clip2'
)
,real as (
    select store_code,time_region as class,data_time,calc_date_t,real_qty,forecast_qty baseline_qty,ds
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    where ds>='{bizdate}'
    AND model='final' and calc_date_t=1 and real_qty>0
),
holiday as (
    select store_code,time_region as class,data_time,calc_date_t,real_qty,forecast_qty model_holiday_qty,ds
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    where ds>='{bizdate}'
    AND model='holiday' and calc_date_t=1 and real_qty>0
)

SELECT 
    a.store_code,a.class,a.forecast_date,b.real_qty,
    a.model_catboost_qty cat_qty,b.baseline_qty,c.model_holiday_qty holiday_qty
FROM base a 
INNER JOIN real b ON a.store_code = b.store_code and a.class=b.class and a.forecast_date=b.ds
LEFT JOIN holiday c ON a.store_code = c.store_code and a.class=c.class and a.forecast_date=c.ds




SELECT SUM(ABS(a.real_qty - a.forecast_qty)) / SUM(real_qty) AS ddr,
       SUM(real_qty) real_qty_sum,
       SUM(a.forecast_qty) forecast_qty_sum
FROM (
    SELECT store_code,
           data_time,
           calc_date_t,
           SUM(forecast_qty) AS forecast_qty,
           SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    WHERE ds IN (
        '20250430','20260501','20260502','20260503','20260504','20260505',
        '20260510',
        '20260520','20260521',
        '20260601'
    )
      AND model = 'final'
      AND calc_date_t = 1
      AND real_qty > 0
    GROUP BY store_code, data_time, calc_date_t
) a
INNER JOIN (
    SELECT store_code
    FROM uds.ads_pub_store_basic_df
    WHERE ds = (SELECT MAX(ds) FROM uds.ads_pub_store_basic_df)
) b ON a.store_code = b.store_code