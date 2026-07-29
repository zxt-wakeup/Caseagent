--@exclude_input=edw_prd.dwd_black_list_day
--odps sql 
--********************************************************************--
--创建时间:2022-08-15 09:39:48
--创建者:刘杰 
--所属主题：桌数预测
--功能说明：清洗特殊日期对预测数据的影响
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH data_replace AS 
    (SELECT 
        store_code,time_region,real_qty,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day
        ,ROW_NUMBER() OVER(PARTITION BY store_code,time_region,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM 
        alg_prd.ods_forecast_table_basedata_di
    WHERE 
        ds >= '${start}'
    AND ds < '${bizdate}'
    AND ds NOT IN (SELECT adb_time 
                    FROM edw_prd.dwd_black_list_day 
                    WHERE store_code = '*' AND category = '*' AND dish_code = '*')
    )

INSERT OVERWRITE TABLE alg_prd.ods_forecast_table_basedata_fix_di PARTITION (ds='${bizdate}')
SELECT 
    a.store_code
    ,a.time_region
    ,IF(b.flag IS NULL,a.real_qty,c.real_qty) AS real_qty
FROM 
    alg_prd.ods_forecast_table_basedata_di a
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag 
    FROM edw_prd.dwd_black_list_day 
    WHERE store_code = '*' AND category = '*' AND dish_code = '*'
    AND ABS(DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(adb_time,'yyyymmdd'),'dd')) <=1
    ) b 
ON  a.ds = b.flag
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code AND a.time_region = c.time_region
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'

;
 
    
