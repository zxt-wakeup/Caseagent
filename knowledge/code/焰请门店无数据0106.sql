SELECT *
FROM alg_prd.ads_openstore_store_df
WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df')


SELECT *
FROM alg_prd.ads_openstore_material_df
WHERE ds = MAX_PT('alg_prd.ads_openstore_material_df')
  AND shop_name LIKE '焰请%'

SELECT  *
FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df
WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
  AND shop_name LIKE '焰请%'

SELECT  *
FROM    alg_prd.ads_scm_order_freq_conf_df
WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
  AND pos_store_id in ('6D3C9D38FBE4FB430000000000000007','6D3C9D38F8E4FB43000000000000000D')


---单独配置物料
SELECT *
FROM
    alg_prd.src_jxc_scm_open_goods_shop_material_df a
WHERE
    a.deleted = 0 
    AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
  AND a.shop_id in ('6D3C9D38FBE4FB430000000000000007','6D3C9D38F8E4FB43000000000000000D')

UNION
----配置物料分类
SELECT
    c.shop_id,
    c.shop_name,
    d.material_code
FROM
    alg_prd.src_jxc_scm_open_goods_shop_category_df c
    INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
            ON c.category_id = d.category_id 
        AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
WHERE c.deleted = 0 
    AND c.type = 0 
    AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')

SELECT  shop_id AS pos_store_id
                        ,config_date
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df AS a
                WHERE   hs = '${todayhh}'
                AND config_date >= TO_DATE('${today}','yyyymmdd')
  AND a.shop_id in ('6D3C9D38FBE4FB430000000000000007','6D3C9D38F8E4FB43000000000000000D')

SELECT *
FROM cmdm.dim_pub_store_basic
WHERE ds = '20260105'
;