--odps sql 
--********************************************************************--
--创建时间:2022-09-23 10:47:20
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH model_priority AS (
    SELECT 500 AS priority, 'holiday'         AS source UNION ALL
    SELECT 530 AS priority, 'dish_new_v2'     AS source UNION ALL
    SELECT 540 AS priority, 'dish_new'        AS source UNION ALL
    SELECT 545 AS priority, 'mixed_lgb'  AS source UNION ALL
    SELECT 550 AS priority, 'lgbm_stats'      AS source UNION ALL
    SELECT 600 AS priority, 'lgbm_hist'       AS source UNION ALL
    SELECT 650 AS priority, 'lgbm'            AS source UNION ALL
    SELECT 700 AS priority, 'lgbm_package'    AS source UNION ALL
    SELECT 800 AS priority, 'hw'              AS source UNION ALL
    SELECT 900 AS priority, 'pocket'          AS source
)

INSERT OVERWRITE TABLE  alg_prd.dws_forecast_dish_sale_result_di PARTITION (ds='${bizdate}')
SELECT 
    m.store_code
    ,m.dish_unicode
    ,m.forecast_date
    ,if(m.forecast_qty=0,s.sale_quantity,m.forecast_qty) AS forecast_qty
    ,concat(m.calc_log,IF(NVL(s.sale_quantity,0) <> 0 ,',菜品预测统计数据(兜底)：' || s.sale_quantity , '/')) AS calc_log
    ,m.version
    ,m.source
FROM (
    SELECT 
        store_code
        ,dish_unicode
        ,forecast_date
        ,IF(NVL(forecast_qty,0.1)<=0,0.1,forecast_qty) AS forecast_qty
        ,REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
         REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
         REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
         REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
         REPLACE(REPLACE(calc_log,'forecast_ratio','菜品占同类比'),
             'calssify_forecast_qty','分类销量'),
             'store_code  type ',''),
             'store_code','门店编码(共用特征)'),
             'dish_type','菜品小类编码(共用特征)'),
             'ds','业务日期'),
             'city','城市编码(共用特征)'),
             'province','省份编码(共用特征)'),
             'mj:','是否美甲店(共用特征):'),
             'wk:','周几(共用特征):'),
             'lag1:','昨日销量:'),
             'lag7:','7日前销量:'),
             'lag8:','8日前销量:'),
             'sum3:','上周前3日销量:'),
             'sum7:','上周总销量:'),
             'sum10:','本周前3日销量:'),
             'sum14:','本周总销量:'),
             'trend1:','第1日销量/第8日销量:'),
             'trend3:','上周前3日销量/本周前3日销量:'),
             'trend7:','上周总销量/本周总销量:'),
	         'period:','7日前销量/上周总销量:'),
             'dtype: object','') AS calc_log
        ,version
        ,source
    FROM 
        (SELECT 
            b1.store_code,b1.dish_unicode,b1.forecast_date
            ,b1.forecast_qty
            ,b1.source,b1.calc_log,b1.version,b2.source as source2
            ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.dish_unicode,b1.forecast_date ORDER BY b2.priority) AS rn  
        FROM 
            (SELECT a.store_code
                   ,a.dish_unicode
                   ,a.forecast_date
                   --,a.forecast_qty
                   ,CASE WHEN b.weight IS NULL THEN a.forecast_qty
                           ELSE NVL(b.weight,1) * a.forecast_qty
                    END AS forecast_qty
                   ,a.source
                   --,a.calc_log
                   ,CASE WHEN b.weight IS NULL THEN a.calc_log
                           ELSE a.calc_log || ' 手动权重buffer为：' || b.weight || ',原始预测值为：' || a.forecast_qty
                                           || '修正预测值为：' || NVL(b.weight,1) * a.forecast_qty
                       END AS calc_log
                   ,a.version
            FROM alg_prd.dwd_forecast_dish_sale_model_di AS a
            LEFT JOIN alg_prd.ods_forecast_dish_manual_df AS b --添加手动权重buffer
                ON a.store_code = b.store_code
                AND a.dish_unicode = b.dish_unicode
                AND a.forecast_date >= b.start_ds
                AND a.forecast_date <= b.end_ds
                AND b.ds = MAX_PT('alg_prd.ods_forecast_dish_manual_df')
                AND is_er = 'Y'
            WHERE a.ds = '${bizdate}'
            AND a.source IN ('lgbm_stats','lgbm_hist','pocket','holiday','lgbm_package','dish_new_v2','mixed_lgb')--,'dish_new'
            AND a.forecast_qty IS NOT NULL
            --AND a.store_code = '100644'
            ) b1
        LEFT JOIN model_priority   b2
        ON  b1.source = b2.source
        ) a
    WHERE a.rn = 1
    ) m 
LEFT JOIN (
    SELECT 
        store_code
        ,dish_unicode
        ,forecast_date
        ,sale_quantity
    FROM alg_prd.dwd_forecast_dish_sale_statistics_di
    WHERE ds='${bizdate}'
    ) s 
ON m.store_code = s.store_code
AND m.dish_unicode = s.dish_unicode
AND m.forecast_date = s.forecast_date
;