--odps sql 
--********************************************************************--
--创建时间:2022-08-15 15:05:40
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate_8}'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate}') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic_status b 
                    where ds = '${bizdate}' 
                    AND store_type = '大陆'
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic_status b 
                    where ds = '${bizdate}' 
                    AND store_type = '大陆') t2
        ON t1.tt = t2.tt)
,nt AS(SELECT   store_code
                  ,adb_time
                  ,real_qty
                  ,row_number() OVER (PARTITION BY t2,store_code ORDER BY adb_time ASC) AS ab_day --bizdate当天如果=2即未来7天预测均填0
            FROM (SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds <= '${bizdate}'
                              AND b.ds >= '${bizdate_1}'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate_1}') a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds <= '${bizdate}'
                                          AND b.ds >= '${bizdate_1}'
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))
INSERT OVERWRITE TABLE alg_prd.ads_forecast_sale_evaluation_di PARTITION (ds,model)
SELECT 
    UUID() AS data_id,
    str.store_code,
    str.time_region,
    str.date_day AS adb_time,
    to_date(str.date_day,'yyyymmdd') AS data_time
    ,CASE WHEN nvl(a.forecast_buss_income,0) >= 0 THEN a.forecast_buss_income
        ELSE 0 END     AS forecast_sale
    ,nvl(b.real_buss_income,0) AS real_sale,
    a.version,
    a.source,
    'final' AS model_name,
    GETDATE() AS etl_time,
    str.date_day AS ds,
    'final' AS model
FROM str
LEFT JOIN (
    SELECT 
        store_code
        ,ds
        ,time_region
        ,buss_income_total AS real_buss_income                       
    FROM alg_prd.ods_forecast_sale_table_basedata_di
    WHERE ds >= '${last2_bizdate}'
    ) b
ON str.store_code = b.store_code
AND str.date_day = b.ds
AND str.time_region = b.time_region
LEFT JOIN(
    SELECT 
        store_code
        ,forecast_date
        ,time_region
        ,forecast_buss_income
        ,source
        ,version
    FROM alg_prd.dws_forecast_sale_result_di
    WHERE ds = '${last1_bizdate}' 
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    UNION ALL 
    SELECT 
        store_code
        ,forecast_date
        ,time_region
        ,forecast_buss_income
        ,source
        ,version
    FROM alg_prd.dws_forecast_sale_result_di
    WHERE ds = '${bizdate}'
    AND forecast_date > '${bizdate}'
    ) a 
ON str.store_code = a.store_code
AND str.date_day = a.forecast_date
AND str.time_region = a.time_region
WHERE --连续两天桌数为0 去掉
        NOT EXISTS(SELECT 1
                    FROM nt 
                    WHERE nt.ab_day >= 2
                        AND str.store_code = nt.store_code
                    )
;




 