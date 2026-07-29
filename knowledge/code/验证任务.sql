SELECT 
    *
FROM 
    alg_prd.ads_forecast_dish_sale_data_di
WHERE 
    ds = '20230731'
AND biz_date = '20230801'
AND store_code = '101139';

SELECT shop_id,material_code,surplus_available_stock FROM alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = MAX_PT ('alg_prd.src_seal_stock_scm_inventory_12_df') AND dr = 'N' AND shop_id = 'C1335267BC000000A60000000016E000';

SELECT 
    * FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') and STATUS  = '1'
   AND customer_code = '0N50000128' AND sap_code = '4005021';

SELECT shop_id,material_code,grounding_time FROM alg_prd.src_sealstock_scm_material_grounding_history_hf WHERE ds = MAX_PT ('alg_prd.src_sealstock_scm_material_grounding_history_hf')
AND shop_id = 'C1335267BC000000A60000000016E000';



WITH 
------排除成品菜
cpc AS (SELECT 
            store_code,material_code 
        FROM alg_prd.dwd_algo_ikms_material_forecast_df 
        WHERE ds = MAX_PT ('alg_prd.dwd_algo_ikms_material_forecast_df')
        GROUP BY 
            store_code,material_code
        
)
------门店区域BOM
,md AS (SELECT a.store_code,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    AND a.nation_code = 'CN'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    AND a.nation_code = 'CN'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
SELECT * FROM d_bom WHERE store_code = '101139' AND dish_code = '09040049';

SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N' AND bom_relate_id = 'C2705956140000008E00000000357001';

SELECT * FROm alg_prd.ods_feishu_material_recommend_check_di
WHERE hs = '2023080118';