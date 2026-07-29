--odps sql 
--********************************************************************--
--创建时间:2023-03-30 12:44:33
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (SELECT dish_unicode,SUM(sale_quantity) AS qty
            FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di
            WHERE ds >= replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -8, 'dd'),1,10),'-','')
            AND ds < '${bizdate}'
            AND dish_unicode IN ('13105','71034','77261','13103','1001427') --多选n
            GROUP BY dish_unicode)
    ,tb1 AS (SELECT dish_unicode,qty,(SELECT SUM(qty) FROM tb) AS qty_num,2 AS pg_num,'c02' AS act_dish_type FROM tb
            UNION ALL
             SELECT dish_unicode,qty,(SELECT SUM(qty) FROM tb) AS qty_num,3 AS pg_num,'c04' AS act_dish_type  FROM tb
            )
    ,tb2 AS (SELECT dish_unicode
                    ,act_dish_type
                    ,qty/qty_num*pg_num AS pg_size  --单品销量/总销量*套餐销量
            FROM tb1)
--INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION (ds='${bizdate}',source = 'lgbm_package')
SELECT a.store_code
      ,b.dish_unicode
      ,a.adb_time AS forecast_date
      ,IF(b.qty_size*NVL(a.forecast_qty,0.01)<=0,0.01,b.qty_size*NVL(a.forecast_qty,0.01)) AS forecast_qty 
      ,'' AS calc_log
      ,a.version
FROM alg_prd.dwd_forecast_dish_package_model_di AS a
JOIN (SELECT t.package_dish_code --套餐编码
            ,t.package_dish_name --套餐名称
            ,CASE WHEN t.package_dish_code IN ('1000000145','1000000151') THEN 'c02'  --228/238日销双人餐
                  WHEN t.package_dish_code IN ('1000000146','1000000152') THEN 'c04'  --388/398日销四人餐
                ELSE NULL END AS act_dish_type --套餐类型
            ,t.type_name         --套餐名称
            ,t.dish_code         --菜品编码
            ,t.dish_name         --菜品名称
            ,t.standard_name     --规格名称
            ,t.dish_unicode      --菜品短编码
            ,CASE WHEN t.standard_name IN ('半份','整份') THEN 1
                  WHEN t.dish_unicode in ('20027','60001','60006') THEN CAST(t.standard_name AS INT)
                  WHEN tb2.dish_unicode IS NOT NULL THEN tb2.pg_size
                ELSE NULL END AS qty_size
        FROM alg_prd.ods_activity_dish_df AS t 
        LEFT JOIN tb2 
               ON t.dish_unicode = tb2.dish_unicode
              AND CASE WHEN package_dish_code IN ('1000000145','1000000151') THEN 'c02'  --228/238日销双人餐
                  WHEN package_dish_code IN ('1000000146','1000000152') THEN 'c04'  --388/398日销四人餐
                ELSE NULL END = tb2.act_dish_type
       WHERE t.ds = max_pt('alg_prd.ods_activity_dish_df')) AS b 
    ON a.act_dish_type = b.act_dish_type
WHERE a.ds = '${bizdate}'

SELECT *
FROM alg_prd.dwd_forecast_dish_package_model_di AS a
WHERE ds = 20230329
;

WITH tb AS (SELECT dish_unicode,SUM(sale_quantity) AS qty
            FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di
            WHERE ds >= replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -8, 'dd'),1,10),'-','')
            AND ds < '${bizdate}'
            AND dish_unicode IN ('13105','71034','77261','13103','1001427') --多选n
            GROUP BY dish_unicode)
    ,tb1 AS (SELECT dish_unicode,qty,(SELECT SUM(qty) FROM tb) AS qty_num,2 AS pg_num,'c02' AS act_dish_type FROM tb
            UNION ALL
             SELECT dish_unicode,qty,(SELECT SUM(qty) FROM tb) AS qty_num,3 AS pg_num,'c04' AS act_dish_type  FROM tb
            )
    ,tb2 AS (SELECT dish_unicode
                    ,act_dish_type
                    ,qty/qty_num*pg_num AS pg_size  --单品销量/总销量*套餐销量
            FROM tb1)
SELECT t.package_dish_code --套餐编码
            ,t.package_dish_name --套餐名称
            ,CASE WHEN t.package_dish_code IN ('1000000145','1000000151') THEN 'c02'  --228/238日销双人餐
                  WHEN t.package_dish_code IN ('1000000146','1000000152') THEN 'c04'  --388/398日销四人餐
                ELSE NULL END AS act_dish_type --套餐类型
            ,t.type_name         --套餐名称
            ,t.dish_code         --菜品编码
            ,t.dish_name         --菜品名称
            ,t.standard_name     --规格名称
            ,t.dish_unicode      --菜品短编码
            ,CASE WHEN t.standard_name IN ('半份','整份') THEN 1
                  WHEN t.dish_unicode in ('20027','60001','60006') THEN CAST(t.standard_name AS INT)
                  WHEN tb2.dish_unicode IS NOT NULL THEN tb2.pg_size
                ELSE NULL END AS qty_size
        FROM alg_prd.ods_activity_dish_df AS t 
        LEFT JOIN tb2 
               ON t.dish_unicode = tb2.dish_unicode
              AND CASE WHEN package_dish_code IN ('1000000145','1000000151') THEN 'c02'  --228/238日销双人餐
                  WHEN package_dish_code IN ('1000000146','1000000152') THEN 'c04'  --388/398日销四人餐
                ELSE NULL END = tb2.act_dish_type
       WHERE t.ds = max_pt('alg_prd.ods_activity_dish_df')


-------菜品预测模型
SELECT *
            FROM alg_prd.dwd_forecast_dish_sale_model_di
            WHERE ds >= '${bizdate}'
            AND forecast_date = ds + 1
            AND source IN ('lgbm_package')
            AND store_code = '100644'
            AND dish_unicode like '%30270'
            ;

------实际销量
SELECT ds,act_dish_type,SUM(real_qty)
            FROM alg_prd.ods_forecast_dish_package_di
            WHERE ds >= '${bizdate}'
            AND store_code = '100644'
            AND dish_unicode like '%30270'
    group by act_dish_type,ds
            ;
-------套餐预测
SELECT *
FROM alg_prd.dwd_forecast_dish_package_model_di
where ds >= '${bizdate}'
            AND adb_time = ds + 1
            AND store_code = '100644'


------实际套餐销量
SELECT ds,act_dish_type,SUM(real_qty)
            FROM alg_prd.ods_forecast_dish_package_di
            WHERE ds >= '${bizdate}'
            AND store_code = '100644'
            AND type='rollup'
    group by act_dish_type,ds
            ;

----菜品准确率
SELECT a.forecast_date 
    ,AVG(forecast_qty) 
    ,AVG(real_qty)
    ,SUM(IF(forecast_qty>real_qty,forecast_qty-real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(forecast_qty<real_qty,real_qty-forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(real_qty-forecast_qty))/SUM(real_qty) AS ddr
            FROM alg_prd.dwd_forecast_dish_sale_model_di AS a
            LEFT JOIN (SELECT ds,store_code,dish_unicode,SUM(real_qty) AS real_qty
                                FROM alg_prd.ods_forecast_dish_package_di
                                WHERE ds >= '${bizdate}' 
                                AND type='details'
                                group by dish_unicode,store_code,ds) AS b   
                ON a.forecast_date = b.ds
                AND a.dish_unicode = b.dish_unicode
                AND a.store_code = b.store_code
            WHERE a.ds >= '${bizdate}'
            AND a.forecast_date = a.ds + 1
            AND a.source IN ('lgbm_package')
    GROUP BY a.forecast_date 
            ;


--验证预测套餐准确率
SELECT *
            FROM alg_prd.dwd_forecast_dish_sale_model_di AS a
            WHERE a.ds = '${bizdate}'
            AND a.source IN ('lgbm_package')
            AND store_code = '100644'
            AND dish_unicode = '30270'
            ;

SELECT ds,store_code,dish_unicode,SUM(real_qty) AS real_qty
                                FROM alg_prd.ods_forecast_dish_package_di
                                WHERE ds = '${bizdate}' 
                                AND type='details'
            AND store_code = '100644'
                                group by dish_unicode,store_code,ds

--
alg_prd.dwd_forecast_dish_sale_model_di


SELECT shop_id
      ,get_json_object(items, '$[0].item_code') as dish_code
      ,get_json_object(items, '$[1].item_code') as dish_name
      ,IF(front_name LIKE '%周末%','all','12345') AS if_type
      ,REPLACE(SUBSTR(effective_start_time,1,10),'-','') AS effective_start_time
      ,REPLACE(SUBSTR(effective_end_time,1,10),'-','') AS effective_end_time
FROM udi.ods_marketing_coupon_template_df
LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as shop_id
WHERE ds = 20231206
AND item_name LIKE '%富得牛油%'
;