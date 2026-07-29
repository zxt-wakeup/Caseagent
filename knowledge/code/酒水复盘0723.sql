
SELECT a.ds,c.category_name
      ,SUM(sale_quantity) AS "销量"
      ,SUM(sale_quantity)/COUNT(DISTINCT a.store_code) AS "店均销量"
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a
JOIN (SELECT store_code,dish_code,dish_unicode
    FROM cmdm.dim_itm_dish 
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
      GROUP BY store_code,dish_code,dish_unicode
    ) AS b
       ON a.dish_unicode = b.dish_unicode
      AND b.store_code = a.store_code
JOIN alg_prd.dwd_dish_basck_classify_df AS c
       ON b.dish_code = c.dish_code
      AND c.store_code = a.store_code
      AND c.ds = a.ds
      AND c.category_id IN (38,39,40)
WHERE a.ds >= 20240101
GROUP BY a.ds,c.category_name
ORDER BY a.ds,c.category_name
;


SELECT a.ds
      ,SUM(real_qty) AS "销量"
FROM alg_prd.ods_forecast_sale_table_basedata_di AS a 
WHERE a.ds >= 20240101
GROUP BY a.ds
ORDER BY a.ds
;

SELECT store_code,store_name
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '{arg}'
      AND store_type = '大陆'
      AND store_status_code NOT IN ('0','3')
      AND store_code IN (SELECT store_code
                FROM cmdm.dim_pub_store_basic 
                WHERE ds = TO_CHAR(DATEADD(TO_DATE('{arg}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                AND store_type = '大陆'
                AND store_status_code IN ('0','3'))

SELECT store_code,store_name
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '20250722'
      AND store_type = '大陆'
      AND store_status_code NOT IN ('0','3')
      AND store_code IN (SELECT store_code
                FROM cmdm.dim_pub_store_basic 
                WHERE ds LIKE '202507%'
                AND store_type = '大陆'
                AND store_status_code IN ('0','3'))


SELECT  SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,1- SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,1- SUM(ABS(a.real_qty-(a.forecast_qty/1.03)))/SUM(real_qty) AS ddr
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
JOIN alg_prd.dwd_dish_basck_classify_df AS c
       ON a.dish_code = c.dish_code
      AND c.store_code = a.store_code
      AND c.ds = a.ds
      AND c.category_id IN (38)
WHERE a.ds > '20250730'
AND a.ds <= '20250813'
AND model = 'final'
AND a.dish_type_children_code = '4567'
GROUP BY a.ds
;

SELECT category_id,category_name,(1)
FROM alg_prd.dwd_dish_basck_classify_df AS c
WHERE c.ds = '${bizdate}'
group by category_id,category_name