
SELECT 
    b.store_code,a.sap_code AS material_code,sku_code
FROM
    (SELECT 
        customer_code,sap_code,sku_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') AND status = 1
    GROUP BY 
        customer_code,sap_code,sku_code
    ) a 
INNER JOIN 
    (SELECT  
        store_code,pos_store_id,code
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) b
ON  a.customer_code = b.code
WHERE b.store_code = '100644'