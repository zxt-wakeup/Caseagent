--odps sql 
--********************************************************************--
--创建时间:2026-02-05 13:54:43
--创建者:童尧-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH real_data AS 
    (SELECT 
        data_time
        ,store_code
        -- ,store_name
        ,type
        ,order_channel
        ,SUM(real_order) AS real_order
        ,ds                                           
    FROM     
        alg_prd.ods_forecast_takeout_basedata_di                      
    WHERE    
        ds = '${bizdate}'
    GROUP BY data_time,store_code,type, order_channel, ds
    )

,pred_base AS 
    (
    SELECT  
        ts_store_code AS store_code
        ,store_name
        ,type
        ,forecast_date
        ,forecast_order
        ,work_time
        ,business_hours
        ,CAST(GET_JSON_OBJECT(replace(replace(forecast_order_platform,' ',''), '\'', '"'), '$.美团') AS BIGINT) AS mt_order
        ,CAST(GET_JSON_OBJECT(replace(replace(forecast_order_platform,' ',''), '\'', '"'), '$.京东') AS BIGINT) AS jd_order
        ,CAST(GET_JSON_OBJECT(replace(replace(forecast_order_platform,' ',''), '\'', '"'), '$.饿了么') AS BIGINT) AS ele_order
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM    
        alg_prd.dwd_algo_takeout_forecast_di
    WHERE ds >= '${bizdate8}' AND ds <= '${bizdate}' 
        AND forecast_date > '${bizdate}' 
)

,pred_data AS (
    SELECT
        store_code, store_name, type, forecast_date, work_time, business_hours,
        '合计' AS order_channel,
        CAST(forecast_order AS BIGINT) AS forecast_orders,
        calc_date,
        calc_date_t
    FROM pred_base

    UNION ALL        
    SELECT
        store_code, store_name, type, forecast_date, work_time, business_hours,
        '美团' AS order_channel,
        mt_order AS forecast_orders,
        calc_date,
        calc_date_t
    FROM pred_base

    UNION ALL
    SELECT
        store_code, store_name, type, forecast_date, work_time, business_hours,
        '京东' AS order_channel,
        jd_order AS forecast_orders,
        calc_date,
        calc_date_t
    FROM pred_base

    UNION ALL
    SELECT
        store_code, store_name, type, forecast_date, work_time, business_hours,
        '饿了么' AS order_channel,
        ele_order AS forecast_orders,
        calc_date,
        calc_date_t
    FROM pred_base
)


,str AS 
    (
        SELECT t1.date_day,t2.store_code,t2.store_name,t2.type,t2.order_channel
        FROM (
                SELECT 
                    REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day
                    ,'1' AS tt
                FROM cmdm.dim_date_ya a 
                WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${today_14}'
                    AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate}'
                ) t1
        LEFT JOIN (
                    SELECT DISTINCT 
                        store_code
                        ,store_name
                        ,type
                        ,order_channel
                        ,'1' AS tt
                    FROM pred_data
                    ) t2
        ON t1.tt = t2.tt
)


INSERT OVERWRITE TABLE alg_prd.ads_forecast_takeout_evaluation_di PARTITION (ds, calc_date_t)
SELECT 
    uuid() AS data_id  
    ,str.store_code
    ,str.store_name
    ,str.type
    ,str.order_channel
    ,CASE 
        -- WHEN NVL(pred_data.forecast_orders,0) >= 0 THEN pred_data.forecast_orders
        WHEN NVL(pred_data.forecast_orders,0) > 0 THEN pred_data.forecast_orders
        ELSE 0 
    END AS forecast_order
    ,nvl(real_data.real_order,0) AS real_order
    ,str.date_day AS data_time
    ,NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')) AS calc_date
    ,NVL(pred_data.work_time, '00:00-23:59') AS work_time
    ,CAST(NVL(pred_data.business_hours, '24') AS STRING) AS business_hours
    ,str.date_day
    ,NVL(pred_data.calc_date_t,0) AS calc_date_t
FROM str
LEFT JOIN real_data
ON str.date_day = real_data.ds
    AND str.store_code = real_data.store_code
    -- AND str.store_name = real_data.store_name
    AND str.type = real_data.type
    AND str.order_channel = real_data.order_channel
LEFT JOIN pred_data
ON str.date_day = pred_data.forecast_date
    AND str.store_code = pred_data.store_code
    AND str.store_name = pred_data.store_name
    AND str.type = pred_data.type
    AND str.order_channel = pred_data.order_channel
WHERE str.date_day >= NVL(pred_data.calc_date,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd'))
;


-----------------------------------------------------------------------
--回刷当月实际值
-----------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.ads_forecast_takeout_evaluation_di PARTITION (ds, calc_date_t)
SELECT
    a.data_id,
    a.store_code,
    a.store_name,
    a.type,
    a.order_channel,
    a.forecast_order,
    NVL(b.real_order,a.real_order),
    a.data_time,
    a.calc_date,
    a.work_time,
    a.business_hours,
    a.ds,
    a.calc_date_t
FROM 
    (SELECT
        data_id,store_code,store_name,type,order_channel,forecast_order,real_order,
        data_time,calc_date,work_time,business_hours,ds,calc_date_t
    FROM alg_prd.ads_forecast_takeout_evaluation_di
    WHERE ds>='${bizone}' AND ds<='${bizdate}' 
    ) a
LEFT JOIN 
    (SELECT 
        store_code,type,order_channel,ds,SUM(real_order) AS real_order
    FROM alg_prd.ods_forecast_takeout_basedata_di 
    WHERE ds>='${bizone}' AND ds<='${bizdate}'
    GROUP BY store_code,type, order_channel, ds
    ) b
ON a.store_code = b.store_code 
    -- AND a.store_name = b.store_name 
    AND a.type = b.type
    AND a.order_channel = b.order_channel
    AND a.ds = b.ds 
;




-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_forecast_takeout_evaluation_di
--             (
--                 data_id          STRING   COMMENT '主键',
--                 store_code       STRING   COMMENT '门店CODE',
--                 store_name       STRING   COMMENT '门店名称',
--                 type             STRING   COMMENT '业务类型',
--                 order_channel    STRING   COMMENT '订单渠道',
--                 forecast_order   DOUBLE   COMMENT '预测订单',
--                 real_order       DOUBLE   COMMENT '订单数',
--                 data_time        STRING   COMMENT '业务日期',
--                 calc_date        STRING   COMMENT '计算日'
--             ) 
-- COMMENT '外卖订单预测评价数据'
-- PARTITIONED BY(ds STRING, calc_date_t STRING);