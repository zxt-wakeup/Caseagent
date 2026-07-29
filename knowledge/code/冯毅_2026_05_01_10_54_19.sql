--odps sql 
--********************************************************************--
--创建时间:2026-05-01 10:54:26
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
        WHERE ds = 20260429 and source='holiday_cat_v1_clip' 
    )
    ,real as (
        select store_code,time_region as class,data_time,real_qty,forecast_qty baseline_qty,ds
        FROM alg_prd.ads_forecast_table_evaluation_all_di
        where ds=20260430
        AND model='final' and calc_date_t=1 and real_qty>0
    ),
    holiday as (
        select store_code,time_region as class,data_time,real_qty,forecast_qty model_holiday_qty,ds
        FROM alg_prd.ads_forecast_table_evaluation_all_di
        where ds>=20260430
        AND model='holiday' and calc_date_t=1 and real_qty>0
    )
    
    SELECT 
        a.store_code,a.class,a.forecast_date,b.real_qty,
        a.model_catboost_qty cat_qty,b.baseline_qty,c.model_holiday_qty holiday_qty
    FROM base a 
    INNER JOIN real b ON a.store_code = b.store_code and a.class=b.class and a.forecast_date=b.ds
    LEFT JOIN holiday c ON a.store_code = c.store_code and a.class=c.class and a.forecast_date=c.ds