--odps sql 
--********************************************************************--
--创建时间:2025-06-10 14:23:49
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
    SELECT a.store_code
        ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    FROM (
        SELECT a.ds,a.store_code
              ,SUM(real_qty) AS real_qty
              ,SUM(forecast_qty) AS forecast_qty
        FROM alg_prd.ads_forecast_table_evaluation_di AS a
    WHERE a.model = 'final'
    AND a.ds > '${bizdate_30}'
    AND a.ds <= '${bizdate}'
    AND a.real_qty > 0
    GROUP BY a.ds,a.store_code
    ) AS a
    GROUP BY a.store_code
)
INSERT OVERWRITE TABLE alg_prd.ads_alg_scm_shop_future_history_tables_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,b.pos_store_id AS shop_id
      ,b.store_name AS shop_name
      ,CAST(TO_DATE(a.ds, 'yyyymmdd') AS DATE) AS data_time
      ,CAST(SUM(a.forecast_qty) as INT ) AS future_tables_num
      ,CAST(SUM(a.real_qty) as INT ) AS history_tables_num
      ,(1-tb.ddr) AS historical_accuracy
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS b
  ON a.store_code = b.store_code
 AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb
  ON a.store_code = tb.store_code
WHERE a.model = 'final'
  AND a.ds >= '${bizdate}'
GROUP BY a.store_code
      ,b.pos_store_id
      ,b.store_name
      ,a.ds
      ,tb.ddr
;
