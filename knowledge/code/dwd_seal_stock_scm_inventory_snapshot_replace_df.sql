--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=alg_prd.dwd_algo_ikms_material_forecast_df
--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--odps sql 
--********************************************************************--
--创建时间:2023-03-20 14:08:09
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH inventory_8 AS
    (SELECT 
        shop_code,
            material_code,
            surplus_available_stock,
            available_stock,
            source,
            change_time,
            material_unit_code,
            shop_id 
    FROM 
        alg_prd.dws_stock_goods_inventory_snapshot_day_df
    WHERE 
        ds = '${today}'
    )
, material_raplace AS 
    (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    )
,main_material AS 
    (SELECT 
        a.shop_id,b.material_group_id
        ,SUM(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock)*b.conversion_scale) AS surplus_available_stock
        ,SUM(IF(a.available_stock < 0,0,a.available_stock)*b.conversion_scale) AS available_stock
    FROM 
        inventory_8 a
    INNER JOIN  
        material_raplace b
    ON a.material_code = b.material_code
    GROUP BY 
        a.shop_id,b.material_group_id
    )

INSERT OVERWRITE TABLE alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df PARTITION (ds = '${today}')
SELECT 
    c.shop_code,
    a.shop_id,
    b.material_code,
    NVL(c.material_unit_code,sap_unit_code) as material_unit_code
    ,a.surplus_available_stock / b.conversion_scale AS surplus_available_stock
    ,a.available_stock / b.conversion_scale AS available_stock
FROM 
    main_material a 
INNER JOIN
    material_raplace b  
ON  a.material_group_id = b.material_group_id
LEFT JOIN 
    inventory_8 c 
ON  a.shop_id = c.shop_id AND b.material_code = c.material_code
UNION 
SELECT 
   a.shop_code,
   a.shop_id,
    a.material_code,
    a.material_unit_code
    ,CAST(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock) AS DOUBLE ) AS surplus_available_stock
    ,CAST(IF(a.available_stock < 0,0,a.available_stock) AS DOUBLE ) AS available_stock
FROM 
    inventory_8 a  
LEFT JOIN 
    material_raplace b  
ON  a.material_code = b.material_code
where NVL(b.material_group_id,'X') = 'X'
;
---
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df(
--         shop_code STRING,
--          shop_id STRING，
--          material_code STRING,
--          material_unit_code STRING,
--          surplus_available_stock DOUBLE,
--          available_stock DOUBLE
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='库存表替换物料集求和') 
-- LIFECYCLE 60;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_seal_stock_scm_inventory_snapshot_replace_df(
--         shop_code STRING,
--          shop_id STRING，
--          material_code STRING,
--          material_unit_code STRING,
--          surplus_available_stock DOUBLE,
--          available_stock DOUBLE
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='库存表替换物料集求和') 
-- LIFECYCLE 60;