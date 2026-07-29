--odps sql 
--********************************************************************--
--创建时间:2022-09-26 17:02:42
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据   
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_evaluation_di PARTITION (ds,model)
SELECT 
    UUID(),
    pred.store_code,
    pred.forecast_date AS adb_time,
    TO_DATE(pred.forecast_date,'yyyymmdd') AS data_time,
    pred.dish_unicode,
    item.dish_code,
    item.dish_name,
    CASE WHEN SUBSTR(pred.dish_unicode,1,3) = 'pg_' THEN 'pg'
         WHEN item.dish_type_children_code IS NULL THEN '9990001111'
         ELSE item.dish_type_children_code
    END AS dish_type_children_code,
    --NVL(IF(SUBSTR(pred.dish_unicode,1,3) = 'pg_','pg',item.dish_type_children_code),'9990001111') AS dish_type_children_code,
    CASE WHEN SUBSTR(pred.dish_unicode,1,3) = 'pg_' THEN '套餐内菜品'
         WHEN item.dish_type_children_code IS NULL THEN '其他'
         ELSE item.dish_type_children_name
    END AS dish_type_children_name,
    --IF(NVL(item.dish_type_children_code,'9990001111') = '9990001111','其他',item.dish_type_children_name) AS dish_type_children_name,
    IF(pred.forecast_qty = 0,0.01,IF(tc.real_qty IS NOT NULL,tc.real_qty,pred.forecast_qty)) AS forecast_qty,
    real.sale_quantity AS real_qty,
    pred.version,
    pred.source,
    'final' AS model_name,
    GETDATE() AS etl_time,
    pred.calc_log,
    pred.forecast_date AS ds,
    'final' AS model
FROM (
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
    FROM alg_prd.dws_forecast_dish_sale_result_di 
    WHERE ds = '${start}'
    AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    -- WHERE ds >= '${start}' AND ds < '${bizdate}'
    -- AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
    UNION ALL 
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
    FROM alg_prd.dws_forecast_dish_sale_result_di 
    WHERE ds = '${bizdate}'
      AND forecast_date IS NOT NULL
    ) pred --预测
-------------------------------套餐手动处理-------------------
LEFT JOIN (
            SELECT store_code,dish_unicode,real_qty*0.9 AS real_qty
            ,ds,REPLACE(SUBSTR(dateadd(to_date(ds, 'yyyymmdd'), 7, 'dd'),1,10),'-','') AS ds_t
        FROM alg_prd.ads_forecast_dish_sale_evaluation_di
        WHERE ds >= REPLACE(SUBSTR(dateadd(to_date('${bizdate}', 'yyyymmdd'), -7, 'dd'),1,10),'-','')
        AND ds <= REPLACE(SUBSTR(dateadd(to_date('${bizdate_4}', 'yyyymmdd'), -7, 'dd'),1,10),'-','')
        AND dish_unicode = 'pg_32548'
        --AND store_code = '101139'
        AND store_code IN ('101139','108786','109151','120431','115116','105947','100959')
) AS tc 
    ON pred.store_code = tc.store_code
   AND pred.forecast_date = tc.ds_t
   AND pred.dish_unicode = tc.dish_unicode
-------------------------------套餐手动处理-------------------

LEFT JOIN (SELECT store_code
                 ,dish_unicode
                 ,sale_quantity
                 ,ds
           FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di --原始13类菜品
           WHERE ds = '${bizdate}' 
           UNION
           SELECT store_code
                 ,'pg_' || dish_unicode
                 ,SUM(real_qty) AS real_qty
                 ,ds
           FROM alg_prd.ods_forecast_dish_package_new_di  --活动套餐预测全部菜品
           WHERE ds = '${bizdate}' 
             AND type = 'details'
            GROUP BY store_code,dish_unicode,ds
           UNION
           SELECT store_code
                 ,dish_unicode
                 ,sale_quantity
                 ,ds
           FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di  --兜底全部菜品
           WHERE ds = '${bizdate}' 
           ) real
ON pred.store_code = real.store_code
AND pred.dish_unicode = real.dish_unicode
AND pred.forecast_date = real.ds
JOIN(
    SELECT 
        DISTINCT 
        store_code
        ,dish_code
        ,dish_name
        ,NVL(dish_unicode,dish_code) AS dish_unicode --无菜品唯一编码时用菜品编码代替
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
    FROM cmdm.dim_itm_dish AS a
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    AND a.dish_code NOT IN ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
                            FROM (
                                (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                                FROM alg_prd.src_forecast_blacklist_dish_type_df 
                                WHERE ds = MAX_PT('alg_prd.src_forecast_blacklist_dish_type_df') )
                            )

        )
    ) item 
ON pred.store_code = item.store_code
AND REPLACE(pred.dish_unicode,'pg_','') = item.dish_unicode
WHERE pred.store_code IN (
    SELECT store_code 
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' 
    --AND store_status_code = 0
    AND (store_type='大陆' OR city_name IN ('澳门','台湾','香港')) )
;