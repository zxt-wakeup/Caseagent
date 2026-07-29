--odps sql 
--********************************************************************--
--创建时间:2022-08-31 14:33:37
--创建者:孙文润 
--所属主题：算法域
--功能说明：营业收入_桌数预测评价数据
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
(
    store_code    STRING   COMMENT '门店编码',
    time_region   STRING   COMMENT '开台时段',
    adb_time      STRING   COMMENT '业务日期',
    data_time     DATETIME COMMENT '数据时间',
    forecast_sale DOUBLE   COMMENT '预测销售额',
    real_sale     DOUBLE   COMMENT '实际销售额',
    version       STRING   COMMENT '版本号',
    source        STRING   COMMENT '来源',
    model_name    STRING   COMMENT '模型名称',
    type          STRING   COMMENT '业务类型',
    etl_time      DATETIME COMMENT '数据写入时间',
    data_id       STRING  
) 
COMMENT '营业收入_桌数预测评价数据_测试表'
PARTITIONED BY
(
    ds            STRING  ,
    model         STRING  ,
    mhy      STRING   COMMENT '形态'
);



INSERT OVERWRITE TABLE alg_prd.ads_forecast_sale_table_calssify_evaluation_di PARTITION (ds,model,mhy)
SELECT 
     a.store_code    --门店编码',
    ,a.time_region   --开台时段',
    ,a.pred_date AS adb_time      --业务日期',
    ,TO_DATE(a.pred_date,'yyyymmdd') AS data_time     --DATETIME COMMENT '数据时间',
    ,a.pred_qty AS forecast_sale --DOUBLE   COMMENT '预测销售额',
    ,CASE WHEN type = 'qty' THEN c.real_qty
         WHEN type = 'income' THEN c.buss_income_total
    ELSE 0 END AS real_sale     --DOUBLE   COMMENT '实际销售额',
    ,a.version       --版本号',
    ,a.source        --来源',
    ,'hw'      AS model_name    --模型名称',
    ,a.type          --业务类型',
    ,GETDATE()       AS etl_time   --数据写入时间
    ,UUID()          AS data_id 
    ,a.pred_date
    ,'hw'         AS model   
    ,'raw'         AS mhy    
FROM (SELECT store_code
        ,time_region
        ,pred_date
        ,pred_qty
        ,calc_log
        ,version
        ,source
        ,type
        FROM alg_prd.dws_forecast_sale_table_calssify_result_di a
       WHERE ds = '${bizdate}'
        AND source = 'hw'
        AND type IN ('qty','income')
      UNION ALL
      SELECT store_code
        ,time_region
        ,pred_date
        ,pred_qty
        ,calc_log
        ,version
        ,source
        ,type
        FROM alg_prd.dws_forecast_sale_table_calssify_result_di a
       WHERE pred_date = '${bizdate}'
         AND ds = '${bizdate_2}'
         AND source = 'hw'
         AND type IN ('qty','income')) a
 LEFT JOIN(SELECT store_code
                 ,time_region             --开台时段
                 ,buss_income_total       --营业收入
                 ,real_qty  --实际桌数
                 ,ds
             FROM alg_prd.ods_forecast_sale_table_basedata_di
             WHERE ds = '${bizdate}'
            ) c
        ON a.store_code = c.store_code
       AND a.time_region = c.time_region
       AND a.pred_date = c.ds
;
 

WITH tb AS (SELECT ds,type
                  ,store_code
                  ,adb_time
                  ,time_region
                  ,real_sale
                  ,row_number() OVER (PARTITION BY t,store_code,type,time_region ORDER BY adb_time ASC) AS ab_day --bizdate当天如果=2即未来7天预测均填0
            FROM (SELECT ds
                        ,type
                        ,store_code
                        ,adb_time
                        ,time_region
                        ,real_sale
                        ,rank() over(partition by store_code,time_region,type order by adb_time)
                        ,adb_time - rank() over(partition by store_code,time_region,type order by adb_time) as t
                        FROM alg_prd.ads_forecast_sale_table_calssify_evaluation_di
                        WHERE ds >= '${bizdate_1}'
                        AND ds <= '${bizdate}'
                        AND NVL(real_sale,0) < 5
                        --AND store_code = '108445'
                        --AND mhy = 'raw'
                        AND model = 'hw' ))
INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test PARTITION (ds,model,mhy)
SELECT a.store_code
      ,a.time_region
      ,a.adb_time
      ,a.data_time
      ,CASE WHEN tb.ab_day >= 1 AND a.adb_time = '${bizdate}' THEN a.real_sale
            WHEN tb.ab_day >= 2 AND a.adb_time > '${bizdate}' THEN 0
            WHEN tb.ab_day IS NULL THEN a.forecast_sale
      ELSE a.forecast_sale END AS forecast_sale
      --,a.forecast_sale
      ,a.real_sale
      ,a.version
      ,a.source
      ,a.model_name
      ,a.type
      ,a.etl_time
      ,a.data_id
      ,a.ds
      ,a.model
      ,'zz'
FROM alg_prd.ads_forecast_sale_table_calssify_evaluation_di a
LEFT JOIN tb 
       ON tb.adb_time = '${bizdate}'
      AND a.store_code = tb.store_code
      AND a.time_region = tb.time_region
      AND a.type = tb.type
WHERE a.ds >= '${bizdate}'
--AND a.store_code = '108445'
;