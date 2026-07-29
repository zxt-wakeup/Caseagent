--@exclude_input=alg_prd.ods_forecast_table_manual_df
--@exclude_input=cmdm.dim_pub_store_basic_status
--@exclude_input=alg_prd.dwd_forecast_table_model_di
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-08-15 10:45:41
--创建者:刘杰 
--所属主题：桌数预测
--功能说明：结果评价
--加工逻辑：
--影响说明：
--修改说明：1
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = ${bizdate}
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
    FROM    
        alg_prd.dws_forecast_table_result_di
    WHERE   
        ds = '${start}' 
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    UNION ALL
    SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
    FROM    
        alg_prd.dws_forecast_table_result_di
    WHERE   
        ds = '${bizdate}'
    AND forecast_date > '${bizdate}' 
    )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate_14}'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate}') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '${bizdate}' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    --AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '${bizdate}' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    --AND store_status_code = 0
                    ) t2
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
INSERT OVERWRITE TABLE alg_prd.ads_forecast_table_evaluation_di PARTITION (ds,model)
SELECT 
    uuid() AS data_id  
    ,str.store_code
    ,str.time_region
    ,CASE WHEN NVL(pred_data.forecast_qty,0) >= 0 THEN pred_data.forecast_qty
        ELSE 0 END     AS forecast_qty
    ,nvl(real_data.real_qty,0) AS real_qty
    ,pred_data.version
    ,nvl(pred_data.source,"")
    ,'final' as model_name
    ,str.date_day   AS  adb_time
    ,TO_DATE(str.date_day,'yyyymmdd') AS data_time
    ,getdate() AS etl_time
    ,pred_data.calc_log
    ,str.date_day
    ,'final'
    
FROM str
LEFT JOIN 
    real_data
ON str.date_day = real_data.ds
AND str.store_code = real_data.store_code
AND str.time_region = real_data.time_region
LEFT JOIN
    (SELECT a.store_code,a.time_region,a.forecast_date
            ,CAST (ROUND(CASE WHEN b.weight IS NOT NULL THEN weight * forecast_qty
                  ELSE forecast_qty END,0) AS BIGINT) AS forecast_qty                  
            ,source,version,calc_log
    FROM pred_data AS a
    LEFT JOIN alg_prd.ods_forecast_table_manual_df AS b --手动加量
           ON a.store_code = b.store_code
          --AND a.forecast_date >= b.start_ds
          --AND a.forecast_date <= b.end_ds
          AND a.forecast_date = b.cur_day
          AND b.is_er = 'Y'
          AND b.ds = MAX_PT('alg_prd.ods_forecast_table_manual_df')
    ) AS pred_data
ON str.date_day = pred_data.forecast_date
AND str.store_code = pred_data.store_code
AND str.time_region = pred_data.time_region
--WHERE NOT EXISTS(SELECT 1
--                    FROM nt 
--                    WHERE nt.ab_day >= 2
--                        AND str.store_code = nt.store_code
--                    )
;

-----------------------------------------------------------------------
--输入各模型预测数据进行评价
-----------------------------------------------------------------------
WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,SUM(real_qty) AS real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = '${bizdate}'
    GROUP BY 
        store_code
        ,time_region
        ,ds
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
    FROM    
        alg_prd.dwd_forecast_table_model_di
    WHERE   
        ds = '${start}' 
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    UNION ALL
    SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
    FROM    
        alg_prd.dwd_forecast_table_model_di
    WHERE   
        ds = '${bizdate}'
    AND forecast_date > '${bizdate}' 
        )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate_14}'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate}') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '${bizdate}' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    --AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '${bizdate}' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    --AND store_status_code = 0
                    ) t2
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
INSERT OVERWRITE TABLE alg_prd.ads_forecast_table_evaluation_di PARTITION (ds,model)
SELECT 
    uuid() AS data_id  
    ,str.store_code
    ,str.time_region
    ,CASE WHEN NVL(pred_data.forecast_qty,0) >= 0 THEN pred_data.forecast_qty
        ELSE 0 END     AS forecast_qty
    ,nvl(real_data.real_qty,0) AS real_qty
    ,pred_data.version
    ,nvl(pred_data.source,"") AS source
    ,pred_data.source AS model_name
    ,str.date_day   AS  adb_time
    ,TO_DATE(str.date_day,'yyyymmdd') AS data_time
    ,getdate() AS etl_time
    ,pred_data.calc_log
    ,str.date_day
    ,pred_data.source 
    
FROM str
LEFT JOIN 
    real_data
ON str.date_day = real_data.ds
AND str.store_code = real_data.store_code
AND str.time_region = real_data.time_region
LEFT JOIN
    pred_data
ON str.date_day = pred_data.forecast_date
AND str.store_code = pred_data.store_code
AND str.time_region = pred_data.time_region
WHERE  pred_data.source IS NOT NULL   
  --AND NOT EXISTS(SELECT 1
  --                  FROM nt 
  --                  WHERE nt.ab_day >= 2
  --                      AND str.store_code = nt.store_code
  --                  )
;

-----------------------------------------------------------------------
--回刷当月实际值
-----------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.ads_forecast_table_evaluation_di PARTITION (ds,model)
SELECT
  a.data_id,
  a.store_code,
  a.time_region,
  a.forecast_qty,
  NVL(b.real_qty,a.real_qty),
  a.version,
  a.source,
  a.model_name,
  a.adb_time,
  a.data_time,
  a.etl_time,
  a.calc_log，
  a.ds,
  a.model
  
FROM 
    (SELECT
        data_id,store_code,time_region,forecast_qty,real_qty,
        version,source,model_name,adb_time,data_time,etl_time,ds,model,calc_log
    FROM alg_prd.ads_forecast_table_evaluation_di
    WHERE ds>='${bizone}' AND ds<='${bizdate}' 
    ) a
LEFT JOIN 
    (SELECT store_code,time_region,ds,real_qty                                           
    FROM alg_prd.ods_forecast_sale_table_basedata_di WHERE ds>='${bizone}' AND ds<='${bizdate}'
    ) b
 ON a.store_code = b.store_code 
 AND a.time_region = b.time_region AND a.ds = b.ds 
