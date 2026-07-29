WITH tb AS (
SELECT dish_code,dish_unicode,MAX(dish_name) AS dish_name
FROM cmdm.dim_itm_dish
WHERE ds = MAX_PT('cmdm.dim_itm_dish')
  AND dish_code IN ('90000258','90002159','90004338','90004875','9010368','9010019','90007427','90007563')
GROUP BY dish_code,dish_unicode
)
SELECT ds,dish_code,tb.dish_unicode,dish_name,avg(ratio)
FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
JOIN tb 
  ON a.dish_unicode = tb.dish_unicode
WHERE ds >= 20250901
  AND ratio > 0
group by ds,dish_code,tb.dish_unicode,dish_name


SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20250915
;



    -- 计算门店提交的盘点物料全集
    SELECT shop_id -- pos门店id
            ,REPLACE(SUBSTR(inventory_date,1,10),'-','') AS inventory_date --盘点日期
            ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
            ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
            ,WM_CONCAT('#',temp.material_code) AS inventory_material_list -- 当日盘点物料集合
    FROM udi.ods_chain_scm_inventory_count_details_df AS temp
    INNER JOIN(
        -- 只关注酒水差异
        SELECT material_code
                ,parent_category_id
                ,parent_category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
            AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
            AND material_code NOT IN('4026907','4030353','4769583','4039133')
    )temp1             --- --4021261  ， 4039716
    ON temp.material_code = temp1.material_code
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${today}' 
    AND shop_id = '64C75F167D1613EC000163E32A492014'
    GROUP BY shop_id,REPLACE(SUBSTR(inventory_date,1,10),'-','')
;