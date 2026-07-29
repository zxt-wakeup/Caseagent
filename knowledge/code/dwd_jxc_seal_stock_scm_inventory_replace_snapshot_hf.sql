--odps sql 
--********************************************************************--
--create time:2025-11-07 19:44:45
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf(
--     shop_code STRING,
--     shop_id STRING,
--     material_code STRING,
--     material_unit_code STRING,
--     surplus_available_stock DOUBLE,
--     available_stock DOUBLE
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='天级库存表替换物料集求和') 
-- LIFECYCLE 60;



WITH inventory_8 AS (
    SELECT 
        store_code shop_code,
        material_code,
        surplus_available_stock,
        available_stock,
        source,
        change_time,
        material_unit_code,
        pos_store_id shop_id 
    FROM argo_2.dwd_stock_goods_inventory_snapshot_di
    WHERE ds =  ${todayhh}
),
material_raplace AS (
    SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
),
main_material AS (
    SELECT 
        a.shop_id,b.material_group_id
        ,SUM(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock)*b.conversion_scale) AS surplus_available_stock
        ,SUM(IF(a.available_stock < 0,0,a.available_stock)*b.conversion_scale) AS available_stock
    FROM inventory_8 a
    INNER JOIN material_raplace b
    ON a.material_code = b.material_code
    GROUP BY a.shop_id,b.material_group_id
)

insert overwrite table argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf PARTITION (ds = '${todayhh}')
SELECT 
    c.shop_code,
    a.shop_id,
    b.material_code,
    NVL(c.material_unit_code,sap_unit_code) as material_unit_code
    ,a.surplus_available_stock / b.conversion_scale AS surplus_available_stock
    ,a.available_stock / b.conversion_scale AS available_stock
FROM main_material a 
INNER JOIN material_raplace b  
ON a.material_group_id = b.material_group_id
LEFT JOIN inventory_8 c 
ON a.shop_id = c.shop_id AND b.material_code = c.material_code
UNION 
SELECT 
    a.shop_code,
    a.shop_id,
    a.material_code,
    a.material_unit_code
    ,CAST(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock) AS DOUBLE ) AS surplus_available_stock
    ,CAST(IF(a.available_stock < 0,0,a.available_stock) AS DOUBLE ) AS available_stock
FROM inventory_8 a  
LEFT JOIN material_raplace b  
ON a.material_code = b.material_code
where NVL(b.material_group_id,'X') = 'X'
;