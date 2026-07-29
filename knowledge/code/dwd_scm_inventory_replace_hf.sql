--odps sql 
--********************************************************************--
--创建时间:2026-02-06 15:20:40
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH inventory_8 AS (
    SELECT 
        store_code shop_code,
        material_code,
        surplus_available_stock,
        available_stock,
        source,
        change_time,
        material_unit_code,
        material_unit_name,
        pos_store_id shop_id 
    FROM argo_2.dwd_argo_realtime_inventory_hf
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

insert overwrite table argo_2.dwd_scm_inventory_replace_hf PARTITION (ds = '${todayhh}')
SELECT 
    c.shop_code,
    a.shop_id,
    b.material_code,
    NVL(c.material_unit_code,sap_unit_code) as material_unit_code,
    nvl(c.material_unit_name,sap_unit_name) as material_unit_name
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
    a.material_unit_code,
    a.material_unit_name
    ,CAST(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock) AS DOUBLE ) AS surplus_available_stock
    ,CAST(IF(a.available_stock < 0,0,a.available_stock) AS DOUBLE ) AS available_stock
FROM inventory_8 a  
LEFT JOIN material_raplace b  
ON a.material_code = b.material_code
where NVL(b.material_group_id,'X') = 'X'
;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_scm_inventory_replace_hf(
-- 	shop_code STRING,
-- 	 shop_id STRING,
-- 	 material_code STRING,
-- 	 material_unit_code STRING,
--      material_unit_name STRING,
-- 	 surplus_available_stock DOUBLE,
-- 	 available_stock DOUBLE
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='库存表替换物料集求和') 
-- LIFECYCLE 360;

