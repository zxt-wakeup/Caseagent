--odps sql 
--********************************************************************--
--创建时间:2026-04-21 10:56:05
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
WITH tb2 AS (
    select 
    manager_region_name,
    store_name,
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
    AND calc_date_t = 0
    AND ds = '20260420'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
INNER JOIN 
    uds.ads_pub_store_basic_df b 
ON  a.store_code = b.store_code
AND b.ds = MAX_PT('uds.ads_pub_store_basic_df')
GROUP BY 
    a.data_time
    ,manager_region_name
    ,store_name
)
SELECT tb2.data_time AS 日期 
      ,manager_region_name AS 大区
      ,store_name AS 门店
      ,tb2.forecast_qty AS 当日预测值
      ,tb2.real_qty AS 当日实际值
      ,tb2.pdr*100 AS 正向偏差率
      ,tb2.ndr*100 AS 负向偏差率
      ,tb2.ddr*100 AS 综合偏差率
FROM tb2 
WHERE tb2.ddr > 0.3
ORDER BY 
    tb2.ddr DESC
