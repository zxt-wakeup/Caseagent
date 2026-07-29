--odps sql 
--********************************************************************--
--创建时间:2026-04-28 18:16:28
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT ds,sum(real_qty),count(store_code)
    FROM alg_prd.ods_forecast_sale_table_basedata_di
    WHERE ds >= 20250520
      AND ds <= 20250610
GROUP BY ds


SELECT store_code,time_region as class,forecast_date,forecast_qty
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = to_char(date_add(to_date('{bizdate}', 'yyyymmdd'), -1), 'yyyymmdd') and source='lgbm'

UNION

SELECT store_code,time_region as class,forecast_date,forecast_qty
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = to_char(date_add(to_date('{bizdate}', 'yyyymmdd'), -1), 'yyyymmdd') and source='holiday_cat_v3_clip'



SELECT store_code,count(1)
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = 20260523 and source='fore_new'
GROUP BY store_code

SELECT store_code,time_region as class,forecast_date,forecast_qty
FROM 
alg_prd.dws_forecast_table_result_di
WHERE  ds = to_char(date_add(to_date('${bizdate}', 'yyyymmdd'), -1), 'yyyymmdd')




SELECT forecast_date,sum(forecast_qty)
FROM alg_prd.dwd_forecast_table_model_di
WHERE ds = ${bizdate} and source='day_lgbm_v1'
GROUP BY forecast_date


WITH base_ds as (
        select
            to_char(date_time, 'yyyymmdd') as ds,
            1 as flg
        from cmdm.dim_date_ya
        where to_char(date_time, 'yyyymmdd') > '${bizdate}'
        and to_char(date_time, 'yyyymmdd') < to_char(date_add(to_date('${bizdate}', 'yyyymmdd'), 28), 'yyyymmdd')
    )
    SELECT
        a.ds,store_code,class,
        MAX(forecast_qty) qty
    FROM base_ds a 
    inner JOIN (
        SELECT store_code,time_region as class,forecast_date,forecast_qty 
        FROM alg_prd.dwd_forecast_table_model_di
        WHERE ds = to_char(date_add(to_date('${bizdate}', 'yyyymmdd'), -1), 'yyyymmdd') and source='lgbm'

        UNION 

        SELECT store_code,time_region as class,forecast_date,forecast_qty
        FROM alg_prd.dwd_forecast_table_model_di
        WHERE ds = ${bizdate} and source='holiday_cat_v1_clip'

        UNION 

        SELECT store_code,time_region as class,forecast_date,forecast_qty
        FROM alg_prd.dwd_forecast_table_model_di
        WHERE ds = ${bizdate} and source='holiday'
    )b ON a.ds = b.forecast_date
    GROUP BY a.ds,store_code,class