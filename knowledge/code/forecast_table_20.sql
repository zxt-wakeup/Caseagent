--@exclude_input=uds.ads_pub_store_basic_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-09 11:10:55
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
    select 
    REPLACE(SUBSTR(a.data_time,1,10),'-','') AS data_time
    ,SUM(a.forecast_qty) AS forecast_qty --/COUNT(1)
    ,SUM(a.real_qty) AS real_qty  --/COUNT(1)
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    ,'lg' AS lg
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a
    WHERE   
        model = 'final'
    AND calc_date_t = 1
    AND ds = '${bizdate}'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
INNER JOIN 
    uds.ads_pub_store_basic_df b 
ON  a.store_code = b.store_code
AND b.ds = MAX_PT('uds.ads_pub_store_basic_df')
GROUP BY 
    a.data_time
)
,tb2 AS (
    select 
    REPLACE(SUBSTR(a.data_time,1,10),'-','') AS data_time
    ,SUM(a.forecast_qty) AS forecast_qty --/COUNT(1)
    ,SUM(a.real_qty) AS real_qty  --/COUNT(1)
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    ,'lg' AS lg
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_all_di AS a
    WHERE   
        model = 'final'
    AND calc_date_t = 1
    AND ds = '${bizdate}'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
INNER JOIN 
    uds.ads_pub_store_basic_df b 
ON  a.store_code = b.store_code
AND b.ds = MAX_PT('uds.ads_pub_store_basic_df')
and a.real_qty > 0
GROUP BY 
    a.data_time
)
INSERT OVERWRITE TABLE argo_2_dev.forecast_table_20 PARTITION (ds='${today}')
SELECT tb.data_time || '日' AS "日期"
      ,tb2.ddr*100 AS "综合偏差率"
FROM tb2 
JOIN tb
  ON tb2.lg = tb.lg
WHERE tb2.ddr > 0.15
;
