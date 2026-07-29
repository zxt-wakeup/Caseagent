select 
      *
        from 
        alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
 
        where
        a.ds = '20241016'
        AND id = 2112140064291092

        AND a.customer_code = '' AND sap_code = '4736583';

SELECT  *
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = '10'
                AND code IN ('0N30000062','0N50000749') ;