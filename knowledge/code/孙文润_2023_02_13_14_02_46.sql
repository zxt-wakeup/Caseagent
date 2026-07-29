
-----20230105
WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = 20230105
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('20230105','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM    
        alg_prd.dws_forecast_table_result_di
    WHERE   
        ds >= '20221229'
    AND ds <= '20230105' 
    AND forecast_date >= '20230105' 
    )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230113'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230105') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230105' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230105' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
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
                              AND b.ds <= '20230105'
                              AND b.ds >= '20230104'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230105'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230104') a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds <= '20230105'
                                          AND b.ds >= '20230104'
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))
INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
    ,NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230105','yyyymmdd'),1,'dd'),'yyyymmdd')) AS calc_date
    ,str.date_day
    ,'final'
    ,NVL(pred_data.calc_date_t,0) AS calc_date_t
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
WHERE NOT EXISTS(SELECT 1
                    FROM nt 
                    WHERE nt.ab_day >= 2
                        AND str.store_code = nt.store_code
                    )
AND str.date_day >= NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230105','yyyymmdd'),1,'dd'),'yyyymmdd'))
;

WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,SUM(real_qty) AS real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = '20230105'
    GROUP BY 
        store_code
        ,time_region
        ,ds
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('20230105','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM    
        alg_prd.dwd_forecast_table_model_di
    WHERE   
        ds >= '20221229'
    AND ds <= '20230105' 
    AND forecast_date >= '20230105' 
        )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230113'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230105') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230105' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230105' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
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
                              AND b.ds <= '20230105'
                              AND b.ds >= '20230104'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230105'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230104') a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds <= '20230105'
                                          AND b.ds >= '20230104'
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))
INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
    ,NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230105','yyyymmdd'),1,'dd'),'yyyymmdd')) AS calc_date
    ,str.date_day
    ,pred_data.source 
    ,NVL(pred_data.calc_date_t,0) AS calc_date_t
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
  AND NOT EXISTS(SELECT 1
                    FROM nt 
                    WHERE nt.ab_day >= 2
                        AND str.store_code = nt.store_code
                    )
AND str.date_day >= NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230105','yyyymmdd'),1,'dd'),'yyyymmdd'))
;

INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
  a.calc_log,
  a.calc_date,
  a.ds,
  a.model,
  a.calc_date_t
FROM 
    (SELECT
        data_id,store_code,time_region,forecast_qty,real_qty,
        version,source,model_name,adb_time,data_time,etl_time,ds,model,calc_log,calc_date,calc_date_t
    FROM alg_prd_dev.ads_forecast_table_evaluation_all_di
    WHERE ds>='20230101' AND ds<='20230105' 
    ) a
LEFT JOIN 
    (SELECT store_code,time_region,ds,real_qty                                           
    FROM alg_prd.ods_forecast_sale_table_basedata_di WHERE ds>='20230101' AND ds<='20230105'
    ) b
 ON a.store_code = b.store_code 
 AND a.time_region = b.time_region AND a.ds = b.ds;


 -----20230106
 WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = 20230106
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('20230106','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM    
        alg_prd.dws_forecast_table_result_di
    WHERE   
        ds >= '20221230'
    AND ds <= '20230106' 
    AND forecast_date >= '20230106' 
    )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230114'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230106') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230106' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230106' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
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
                              AND b.ds <= '20230106'
                              AND b.ds >= '20230105'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230106'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230105') a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds <= '20230106'
                                          AND b.ds >= '20230105'
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))
INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
    ,NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230106','yyyymmdd'),1,'dd'),'yyyymmdd')) AS calc_date
    ,str.date_day
    ,'final'
    ,NVL(pred_data.calc_date_t,0) AS calc_date_t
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
WHERE NOT EXISTS(SELECT 1
                    FROM nt 
                    WHERE nt.ab_day >= 2
                        AND str.store_code = nt.store_code
                    )
AND str.date_day >= NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230106','yyyymmdd'),1,'dd'),'yyyymmdd'))
;


WITH real_data AS 
    (SELECT 
        store_code
        ,time_region
        ,ds
        ,SUM(real_qty) AS real_qty                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds = '20230106'
    GROUP BY 
        store_code
        ,time_region
        ,ds
    )
,pred_data  AS 
    (SELECT  
        store_code,time_region,forecast_date,forecast_qty,source,version,calc_log
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('20230106','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM    
        alg_prd.dwd_forecast_table_model_di
    WHERE   
        ds >= '20221230'
    AND ds <= '20230106' 
    AND forecast_date >= '20230106' 
        )
,str AS 
    (SELECT t1.date_day,t2.store_code,t2.time_region
        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,'1' AS tt
                                    FROM cmdm.dim_date_ya a 
                                    WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230114'
                                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230106') t1
        LEFT JOIN (select store_code,'1' tt,'day' AS time_region
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230106' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
                   UNION ALL 
                   select store_code,'1' tt,'night' AS time_region 
                    from  cmdm.dim_pub_store_basic b 
                    where ds = '20230106' 
                    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
                    AND store_status_code = 0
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
                              AND b.ds <= '20230106'
                              AND b.ds >= '20230105'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '20230106'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '20230105') a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds <= '20230106'
                                          AND b.ds >= '20230105'
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))
INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
    ,NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230106','yyyymmdd'),1,'dd'),'yyyymmdd')) AS calc_date
    ,str.date_day
    ,pred_data.source 
    ,NVL(pred_data.calc_date_t,0) AS calc_date_t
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
  AND NOT EXISTS(SELECT 1
                    FROM nt 
                    WHERE nt.ab_day >= 2
                        AND str.store_code = nt.store_code
                    )
AND str.date_day >= NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('20230106','yyyymmdd'),1,'dd'),'yyyymmdd'))
;

INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_table_evaluation_all_di PARTITION (ds,model,calc_date_t)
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
  a.calc_log,
  a.calc_date,
  a.ds,
  a.model,
  a.calc_date_t
FROM 
    (SELECT
        data_id,store_code,time_region,forecast_qty,real_qty,
        version,source,model_name,adb_time,data_time,etl_time,ds,model,calc_log,calc_date,calc_date_t
    FROM alg_prd_dev.ads_forecast_table_evaluation_all_di
    WHERE ds>='20230101' AND ds<='20230106' 
    ) a
LEFT JOIN 
    (SELECT store_code,time_region,ds,real_qty                                           
    FROM alg_prd.ods_forecast_sale_table_basedata_di WHERE ds>='20230101' AND ds<='20230106'
    ) b
 ON a.store_code = b.store_code 
 AND a.time_region = b.time_region AND a.ds = b.ds;




SELECT * FROM alg_prd_dev.ads_material_recommend_num_di
WHERE ds > 20230210
;
SELECT * FROM alg_prd_dev.algo_smartorder_order_task_hi
WHERE ds > 20230210
;

SELECT * FROM udi.ods_chain_scm_outbound_detail_df WHERE ds = 20230201;

SELECT * FROM udi.ods_chain_scm_material_category_rel_df WHERE ds = 20230201;


------abc品
WITH tb AS 
    (SELECT 
         f.parent_category_id --物料分类
        ,a.shop_id            --POS门店ID
        ,a.shop_name          --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,ROUND(SUM(NVL(a.delivery,0)),2) AS sale_quantity        
    FROM udi.ods_chain_scm_outbound_detail_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.outbound_type_code = 'SHOP_SALE' 
    AND a.delivery_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        f.parent_category_id
        ,a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.material_unit_code
        ,a.material_unit
    )
,qty_s AS (SELECT 
                tb.parent_category_id
                ,tb.shop_id
                ,tb.shop_name
                ,tb.material_name
                ,tb.material_code
                ,SUM(CAST (tb.sale_quantity AS DOUBLE)) AS sale_quantity
                ,sum(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id order by CAST (tb.sale_quantity AS DOUBLE) desc) qty_sum
                ,t_2.qty_total
                ,SUM(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id order by CAST (tb.sale_quantity AS DOUBLE) desc)/t_2.qty_total AS qty_tag
                ,CASE 
                    WHEN SUM(tb.sale_quantity) over(partition by tb.parent_category_id order by tb.sale_quantity desc)/t_2.qty_total <= 0.6 THEN 'A'
                    WHEN SUM(tb.sale_quantity) over(partition by tb.parent_category_id order by tb.sale_quantity desc)/t_2.qty_total <= 0.9 THEN 'B'
                    ELSE 'C'
                END AS is_abc

                ,tb.material_unit
                ,tb.material_unit_code
            FROM    
                tb
            LEFT JOIN (SELECT parent_category_id
                            ,shop_id
                            ,SUM(CAST (sale_quantity AS DOUBLE)) AS qty_total
                    FROM tb
                    GROUP BY parent_category_id
                            ,shop_id) AS t_2
                ON tb.parent_category_id = t_2.parent_category_id
                AND tb.shop_id = t_2.shop_id
            GROUP BY 
                tb.parent_category_id
                ,tb.shop_id
                ,tb.shop_name
                ,tb.material_code
                ,tb.material_name
                ,tb.material_unit_code
                ,tb.material_unit
                ,tb.sale_quantity
                ,t_2.qty_total
)
SELECT parent_category_id
      ,shop_id
      ,shop_name
      ,material_name
      ,material_code
      ,sale_quantity    --物料销量
      ,qty_sum          --累加值
      ,qty_total    --总销量
      ,qty_tag          --占总类别比例
      ,CASE
          WHEN qty_sum/qty_total <= 0.6 THEN 'A'
          WHEN qty_sum/qty_total > 0.6 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.6 THEN 'A' --判断跨临界点的情况
          WHEN qty_sum/qty_total <= 0.9 THEN 'B'
          WHEN qty_sum/qty_total > 0.9 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.9 THEN 'B' --判断跨临界点的情况
        ELSE 'C'
       END AS is_abc
      ,material_unit
      ,material_unit_code
FROM qty_s
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_algo_material_grading_wi(
	parent_category_id STRING COMMENT '物料父类编码',
	shop_id STRING COMMENT 'POS门店ID',
	shop_name STRING COMMENT '门店名称',
	material_name STRING COMMENT '物料名称',
	material_code STRING COMMENT '物料编码',
	sale_quantity DOUBLE COMMENT '物料销量',
	qty_sum DOUBLE COMMENT '物料累加',
	qty_total DOUBLE COMMENT '物料大类总销量',
	qty_tag DOUBLE COMMENT '累加占大类销量比例',
	is_abc STRING COMMENT 'ABC品(6/3/1)',
	material_unit STRING COMMENT '物料单位',
	material_unit_code STRING COMMENT '物料单位编码',
	etl_date STRING COMMENT '数据写入时间'
) 
PARTITIONED BY (ws STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='物料出库ABC品');


         f.parent_category_id --物料分类
        ,a.shop_id            --
        ,a.shop_name          --
        ,a.material_code      --
        ,a.material_name      --
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位




select * FROM alg_prd.dwd_algo_material_grading_wi WHERE ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
;


select * FROM alg_prd_dev.ads_material_recommend_num_di
where ds = 20230212
;
select * FROM alg_prd_dev.algo_smartorder_order_task_hi
where ds = 20230212
;


select * FROM alg_prd.dwd_algo_material_grading_wi
where ws = '20230212'
AND shop_id IN ('C1335267BC000000A60000000016E000','E66F7658D00000008A0000000014B00C','404EC3403C7CD7B9000163E06628F015')