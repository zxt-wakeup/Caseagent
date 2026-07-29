--odps sql 
--********************************************************************--
--创建时间:2022-08-15 14:30:39
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;

WITH real_data AS (
    SELECT 
        store_code,
        time_region,
        buss_income_total_con
    FROM(
        SELECT 
            buss.store_code,
            buss.time_region,
            REGEXP_REPLACE(CONCAT_WS(',',SORT_ARRAY(COLLECT_LIST(CONCAT_WS(':', buss.ds, NVL(buss.buss_income_total,'0'))))),'\\d{8}:','') AS buss_income_total_con,
            SUM(NVL(buss.buss_income_total,'0')) buss_income_total
        FROM (
            SELECT
                store_code,
                busi_date,
                time_region,
                INT(ROUND(buss_income_total)) AS buss_income_total,
                ds
            FROM alg_prd.ods_forecast_sale_basedata_fix_di
            WHERE ds >= '${ds_begin}' 
            AND ds <= '${bizdate}'
            -- AND store_code = '101177'
            ) buss
        GROUP BY 
            buss.store_code,
            buss.time_region
        ) a
        WHERE buss_income_total>0
    ),
forecast_data AS (
    SELECT 
        store_code,
        time_region,
        forecast_buss_income
    FROM(
        SELECT 
            store_code,time_region,hw_pred(buss_income_total_con) as forecast_income_list
        FROM real_data
        )
    LATERAL VIEW EXPLODE(SPLIT(forecast_income_list,',')) col1 AS forecast_buss_income
    )

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_sale_model_di PARTITION (ds='${bizdate}',source='hw')
SELECT 
    store_code,
    time_region,
    to_char(dateadd(to_date('${bizdate}','yyyymmdd'), rn, 'dd'),'yyyymmdd') AS forecast_date,
    INT(ROUND(forecast_buss_income)) as forecast_buss_income,
    '' as calc_log,
    '' as version
FROM(
    SELECT 
        store_code,time_region,forecast_buss_income,ROW_NUMBER() OVER(PARTITION BY store_code,time_region ) AS rn 
    FROM forecast_data
    ) a;

