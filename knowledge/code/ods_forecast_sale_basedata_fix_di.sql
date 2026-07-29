--odps sql 
--********************************************************************--
--创建时间:2022-08-15 13:44:12
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH data_replace AS 
    (SELECT 
        store_code,
        time_region,
        buss_income_total,
        ds,
        WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day,
        ROW_NUMBER() OVER(PARTITION BY store_code,time_region,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM alg_prd.ods_forecast_sale_basedata_di 
    WHERE ds >= '${ds_begin}'
    AND ds < '${bizdate}'
    AND ds NOT IN (
        SELECT DISTINCT adb_time 
        FROM(
            SELECT adb_time FROM edw_prd.dwd_black_list_day WHERE store_code = '*' AND category = '*' AND dish_code = '*'
            )
        )
    ),
data_fix AS (
    SELECT
        a.store_code,
        a.busi_date,
        a.time_region,
        IF(c.adb_time IS NULL,a.buss_income_total,b.buss_income_total) AS buss_income_total,
        a.ds
    FROM alg_prd.ods_forecast_sale_basedata_di a
    LEFT JOIN (
        SELECT 
            store_code,
            time_region,
            buss_income_total,
            week_day
        FROM data_replace
        WHERE rn=1
        ) b
    ON a.store_code = b.store_code
    AND a.time_region = b.time_region
    AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = b.week_day
    LEFT JOIN (
        SELECT DISTINCT adb_time 
            FROM(
                SELECT adb_time FROM edw_prd.dwd_black_list_day WHERE store_code = '*' AND category = '*' AND dish_code = '*'
                )
        ) c
    ON  a.ds = c.adb_time
    WHERE a.ds = '${bizdate}'
    )

INSERT OVERWRITE TABLE alg_prd.ods_forecast_sale_basedata_fix_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code,
    a.ds AS busi_date,
    a.time_region,
    if(a.store_status_code='0',nvl(b.buss_income_total,0),0) AS buss_income_total,
    GETDATE()
FROM (
    SELECT 
        store_code,
        store_status_code,
        'day' as time_region,
        ds
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}'
    AND store_type = '大陆'
    UNION ALL 
    SELECT 
        store_code,
        store_status_code,
        'night' as time_region,
        ds
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}'
    AND store_type = '大陆'
    ) a   
LEFT JOIN (
    SELECT 
        store_code,
        time_region,
        busi_date,
        buss_income_total,
        ds
    FROM data_fix 
    ) b
ON a.store_code = b.store_code
AND a.time_region = b.time_region
AND a.ds = b.ds;
