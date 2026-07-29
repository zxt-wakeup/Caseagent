with base as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.deliverymode') as deliverymode,get_json_object(config_values_json, '$.suppliers') as suppliers
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specifysuppliers')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.deliverymode as deliverymode, a.suppliers as suppliers FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.deliverymode as deliverymode,a.suppliers as suppliers FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specifysuppliers as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data1
                            UNION 
                        SELECT * FROM join_data2
                            UNION
                        SELECT  * FROM join_data3
                            UNION 
                        SELECT  * FROM join_data4
                            UNION 
                        SELECT  * FROM join_data5
                            UNION 
                        SELECT  * FROM join_data6)),
df_supplier as(
        select shop_name as store_name,material_code,deliverymode as new_business_type
        from specifysuppliers where rn=1)
SELECT * from df_supplier;


---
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
                AND c.conversion_sku_id is not null and a.sap_code = '4049136';