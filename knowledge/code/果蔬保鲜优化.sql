select parent_category_name,sum(is_low_rate),COUNT(1) from 
alg_prd.dwd_algo_material_strategy_optimize_di
where ds=MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di') GROUP BY parent_category_name;


select parent_category_name,sum(is_low_rate),avg(is_rate_30),COUNT(1) from 
alg_prd.dwd_algo_material_strategy_optimize_di
where ds=MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di') GROUP BY parent_category_name;


SELECT COUNT(1) FROM (
select 
    b.sap_code AS sap_store_id,
    a.sap_code AS material_code,
    a.source_code,
    a.unit_name,
    a.unit_code,
    NVL(min_quantity,0) AS min_quantity,
    a.business_type,
    sku_properties,
    NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
    NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
    a.tag,
    a.sku_type,
    a.storage_type,
    a.status
from 
alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
inner join 
udi.src_gyl_t_base_organization_df b 
ON a.customer_code = b.code 
inner join 
udi.gyl_t_product_sku_3 c 
on a.source_code = c.source_code  
where
a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
AND c.conversion_sku_id is not null
GROUP BY     b.sap_code,
    a.sap_code,
    a.source_code,
    a.unit_name,
    a.unit_code,
    min_quantity,
    a.business_type,
    sku_properties,
    a.tag,
    a.sku_type,
    a.storage_type,
    a.status);


SELECT gp,COUNT(1) from (
select 
    b.sap_code AS sap_store_id,
    a.sap_code AS material_code,
    COUNT(DISTINCT a.unit_code) as gp
from 
alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
inner join 
udi.src_gyl_t_base_organization_df b 
ON a.customer_code = b.code 
inner join 
udi.gyl_t_product_sku_3 c 
on a.source_code = c.source_code  
where
a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
AND c.conversion_sku_id is not null
GROUP BY b.sap_code,a.sap_code) GROUP BY gp;



