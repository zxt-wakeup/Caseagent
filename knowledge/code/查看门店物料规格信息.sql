
SELECT *
FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf
WHERE   ds = MAX_PT ('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf')
  AND sap_code = '4042091'
;


SELECT  pos_store_id
        ,store_code
        ,code
FROM    cmdm.dim_pub_store_basic a
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      a.sap_store_id = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
  AND store_NAME = '西安五十八店'
;

SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
;