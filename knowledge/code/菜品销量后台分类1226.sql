

WITH ht_dish AS (
    SELECT a.store_code
          ,a.dish_code
          ,a.category_id
          ,a.category_name 
    FROM alg_prd.dwd_dish_basck_classify_df AS a 
    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
)
SELECT b.category_name AS "菜品后台分类"
      ,a.dish_code AS "菜品编码"
      ,a.dish_unicode AS "菜品短编码"
      ,standard_name AS "规格名称"
      ,MAX(dish.dish_name) AS "菜品名称"
      ,SUM(a.real_qty) AS "菜品销量"
      ,COUNT(DISTINCT a.store_code) AS "销售店数量"
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    JOIN ht_dish AS b   --菜品后台分类
    ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    JOIN cmdm.dim_itm_dish AS dish
      ON a.dish_unicode = dish.dish_unicode
     AND dish.ds = MAX_PT('cmdm.dim_itm_dish')
     AND a.store_code = dish.store_code
     AND dish.is_sale = 'Y'
     AND dish.is_delete = 'N'
    JOIN cmdm.dim_pub_store_basic AS st
      ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
     AND a.store_code = st.store_code
     AND st.store_type = '大陆'
    WHERE a.ds >= '20241216'
      AND a.ds <= '20241222'
      AND a.model = 'final'
GROUP BY b.category_name 
      ,a.dish_code 
      ,a.dish_unicode 
      ,standard_name
;