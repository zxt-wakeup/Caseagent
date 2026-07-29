--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=alg_prd.store
--@exclude_input=alg_prd.interval
--@exclude_input=alg_prd.zs
--@exclude_input=alg_prd.outbound
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=udi.ods_chain_t_customer_product_rel_df
--@exclude_input=alg_prd.material_category
--odps sql 
--********************************************************************--
--创建时间:2023-02-21 18:14:29
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH interval AS 
    (SELECT 
        shop_id,material_code,material_name,available_stock,material_unit
    FROM 
        alg_prd.dws_stock_goods_inventory_snapshot_day_df
    WHERE 
        ds = '${bizdate}'
    AND surplus_available_stock > 0
    )
,outbound AS 
    (SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    AND parent_category_name NOT IN ('杂货','测试菜单分类1')
    )
, zs AS 
    (SELECT 
        customer_code,sap_code,business_type
    FROM 
        udi.ods_chain_t_customer_product_rel_df
    WHERE 
        ds = MAX_PT('udi.ods_chain_t_customer_product_rel_df')
    AND business_type = 'FZS'
    AND status = 1
    GROUP BY 
        customer_code,sap_code,business_type
    )
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' AND hh= '8' ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = '${bizdate}'
    AND a.store_status_name = '营业'
    )
INSERT OVERWRITE TABLE alg_prd.ads_algo_material_category_turnover_di PARTITION (ds = '${bizdate}')
SELECT 
    UUID() AS data_id
    ,a.shop_id
    ,b.shop_name
    ,a.material_code
    ,a.material_name
    ,c.parent_category_name
    ,c.parent_category_id
    ,c.category_name
    ,c.category_id
    ,NVL(a.available_stock,0) AS available_stock
    ,NVL(b.sale_quantity,0) AS sale_quantity
    ,a.material_unit
    ,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
    ,GETDATE() AS etl_time
FROM 
    interval a 
INNER JOIN 
    store d 
ON  a.shop_id = d.pos_store_id
INNER JOIN 
    zs e 
ON  d.code = e.customer_code
AND a.material_code = e.sap_code
LEFT JOIN 
    outbound b 
ON  a.shop_id = b.shop_id
AND a.material_code = b.material_code
INNER JOIN 
    material_category c 
ON  a.material_code = c.material_code
;




