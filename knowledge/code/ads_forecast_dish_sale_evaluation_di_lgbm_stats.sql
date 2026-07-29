--odps sql 
--********************************************************************--
--创建时间:2023-09-26 16:46:11
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



-----------------菜品分类与菜品拟合
WITH tb AS (
            SELECT a.cur_day,weight,b.store_code,b.dish_unicode,2 AS flog
            FROM alg_prd.ods_forecast_store_manual_df AS a 
            JOIN ( SELECT a.store_code,a.dish_code,a.dish_unicode,fl.category_id
                        FROM cmdm.dim_itm_dish AS a
                        JOIN (SELECT store_code,dish_code,category_id
                                    FROM alg_prd.dwd_dish_basck_classify_df
                                    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                                ) AS fl
                        ON a.store_code = fl.store_code
                        AND a.dish_code = fl.dish_code
                  WHERE ds = '${bizdate}'
                          --AND dish_code = '90001328'
                          AND is_delete = 'N' 
                          AND is_sale = 'Y'
                  GROUP BY a.store_code,a.dish_code,a.dish_unicode,fl.category_id
            ) AS b
            ON a.store_code = b.store_code
            AND a.code = b.category_id
            WHERE a.ds = '${bizdate}'
              AND a.type = 'dish_type'
            UNION ALL
            SELECT a.cur_day,weight,b.store_code,b.dish_unicode,1 AS flog
            FROM alg_prd.ods_forecast_store_manual_df AS a 
            JOIN ( SELECT a.store_code,a.dish_code,a.dish_unicode,fl.category_id
                        FROM cmdm.dim_itm_dish AS a
                        JOIN (SELECT store_code,dish_code,category_id
                                    FROM alg_prd.dwd_dish_basck_classify_df
                                    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                                ) AS fl
                        ON a.store_code = fl.store_code
                        AND a.dish_code = fl.dish_code
                   WHERE ds = '${bizdate}'
                           --AND dish_code = '90001328'
                           AND is_delete = 'N' 
                           AND is_sale = 'Y'
                   GROUP BY a.store_code,a.dish_code,a.dish_unicode,fl.category_id
            ) AS b
            ON a.store_code = b.store_code
            AND a.code = b.dish_code 
            WHERE a.ds = '${bizdate}'
            AND a.type = 'dish'
)
,tb1 AS (
        SELECT cur_day
            ,weight
            ,store_code
            ,dish_unicode
            ,flog
            ,row_number() OVER (PARTITION BY store_code,cur_day,dish_unicode ORDER BY flog ASC) AS rn
        FROM tb
        WHERE cur_day >= '${bizdate}'
)
,tb2 AS (
    SELECT store_code
      ,dish_unicode
      ,cur_day
      ,weight
    FROM tb1
    WHERE rn = 1
)
INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_evaluation_all_di PARTITION (ds,model,calc_date_t)
SELECT 
    UUID(),
    pred.store_code,
    pred.forecast_date AS adb_time,
    TO_DATE(pred.forecast_date,'yyyymmdd') AS data_time,
    pred.dish_unicode,
    item.dish_code,
    item.dish_name,
    item.dish_type_children_code,
    item.dish_type_children_name,
    pred.forecast_qty,
    real.sale_quantity AS real_qty,
    pred.version,
    pred.source,
    'lgbm_stats' AS model_name,
    GETDATE() AS etl_time,
    '' AS calc_log,
    pred.calc_date,
    pred.forecast_date AS ds,
    'lgbm_stats' AS model,
    pred.calc_date_t
FROM (
    SELECT 
        a.store_code,
        a.dish_unicode,
        a.forecast_date,
        NVL(tb2.weight,1) * forecast_qty AS forecast_qty,
        a.calc_log,
        a.version,
        a.source,
        a.ds
        ,TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(a.ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM alg_prd.dwd_forecast_dish_sale_model_di AS a 
    LEFT JOIN tb2
           ON a.store_code = tb2.store_code
          AND a.dish_unicode = tb2.dish_unicode
          AND a.forecast_date = tb2.cur_day
    WHERE 
        a.ds >= '${bizdate8}'
    AND a.ds <= '${bizdate}' 
    AND a.forecast_date > '${bizdate}'
    AND a.source = 'lgbm_stats'
    ) pred 
LEFT JOIN  alg_prd.ods_forecast_dish_sale_statistics_fix_di real 
ON pred.forecast_date = real.ds 
AND pred.store_code = real.store_code 
AND pred.dish_unicode = real.dish_unicode 
AND real.ds = '${bizdate}'
LEFT JOIN(
    SELECT 
        DISTINCT 
        store_code
        ,dish_unicode
        ,dish_code
        ,dish_name
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
            else dish_type_children_code 
        end as dish_type_children_code
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
            when dish_type_children_name = '饮料' then '饮料' 
            else dish_type_children_name 
        end as dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    ) item 
ON pred.store_code = item.store_code
AND pred.dish_unicode = item.dish_unicode
WHERE pred.store_code IN (
    SELECT store_code 
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' 
    --AND store_status_code = 0
    AND (store_type='大陆' OR city_name IN ('澳门','台湾','香港')) )
    --AND pred.store_code = '100644'
AND pred.forecast_date >= NVL(pred.calc_date,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd'))
;


INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_evaluation_all_di PARTITION (ds,model,calc_date_t)
SELECT
  a.data_id,
  a.store_code,
  a.adb_time,
  a.data_time,
  a.dish_unicode,
  a.dish_code,
  a.dish_name,
  a.dish_type_children_code,
  a.dish_type_children_name,
  a.forecast_qty,
  NVL(b.sale_quantity,a.real_qty),
  a.version,
  a.source,
  'lgbm_stats' AS model_name,
  a.etl_time,
  a.calc_log,
  a.calc_date,
  a.ds,
  'lgbm_stats' AS model,
  a.calc_date_t  
FROM 
    (SELECT
        data_id,store_code,adb_time,data_time,dish_unicode,dish_code,
        dish_name,dish_type_children_code,dish_type_children_name,forecast_qty,
        real_qty,version,source,model_name,etl_time,calc_log,calc_date,ds,
        model,calc_date_t
    FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
    WHERE ds>='${bizone}'  
    --AND store_code = '100644'
      AND model = 'lgbm_stats'
    ) a
LEFT JOIN  (SELECT store_code
                 ,dish_unicode
                 ,sale_quantity
                 ,ds
           FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di
           WHERE ds>='${bizone}'  
           ) b 
ON a.adb_time = b.ds 
AND a.store_code = b.store_code 
AND a.dish_unicode = b.dish_unicode
;