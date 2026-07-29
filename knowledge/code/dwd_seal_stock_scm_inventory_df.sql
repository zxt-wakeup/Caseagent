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
        * 
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds = '${today}'
    AND dr = 'N'
    )


INSERT OVERWRITE TABLE alg_prd.dwd_seal_stock_scm_inventory_df PARTITION (ds = '${today}')
SELECT 
    id,
  shop_code,
  shop_name,
  shop_id,
  province_name,
  province_code,
  city_name,
  city_code,
  depots_name,
  depots_code,
  material_code,
  material_name,
  material_unit_code,
  material_unit,
  goods_name,
  goods_code,
  open_time,
  total_inventory,
  surplus_available_stock,
  available_stock,
  loss_inventory,
  differences_inventory,
  refund_lock_inventory,
  seal_order_lock_inventory,
  refund_inventory,
  status,
  dr,
  creator,
  modifier,
  create_time,
  update_time,
  mapping_goods_py_full,
  mapping_goods_py_short,
  version
FROM 
    inventory_8 a 
-- WHERE NOT EXISTS 
--     (SELECT 1 FROM inventory_12 b WHERE a.shop_id = b.shop_id AND a.material_code = b.material_code)
-- UNION ALL 
-- SELECT 
--     id,
--   shop_code,
--   shop_name,
--   shop_id,
--   province_name,
--   province_code,
--   city_name,
--   city_code,
--   depots_name,
--   depots_code,
--   material_code,
--   material_name,
--   material_unit_code,
--   material_unit,
--   goods_name,
--   goods_code,
--   open_time,
--   total_inventory,
--   surplus_available_stock,
--   available_stock,
--   loss_inventory,
--   differences_inventory,
--   refund_lock_inventory,
--   seal_order_lock_inventory,
--   refund_inventory,
--   status,
--   dr,
--   creator,
--   modifier,
--   create_time,
--   update_time,
--   mapping_goods_py_full,
--   mapping_goods_py_short,
--   version
-- FROM 
--     inventory_12 a
;

WITH material_raplace AS 
    (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    )
,main_material AS 
    (SELECT 
        a.shop_id,b.material_group_id
        ,SUM(IF(a.total_inventory < 0,0,a.total_inventory)*b.conversion_scale) AS total_inventory
        ,SUM(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock)*b.conversion_scale) AS surplus_available_stock
        ,SUM(IF(a.available_stock < 0,0,a.available_stock)*b.conversion_scale) AS available_stock
        ,SUM(IF(a.loss_inventory < 0,0,a.loss_inventory)*b.conversion_scale) AS loss_inventory
        ,SUM(IF(a.differences_inventory < 0,0,a.differences_inventory)*b.conversion_scale) AS differences_inventory
    FROM 
        (SELECT 
            *
        FROM alg_prd.dwd_seal_stock_scm_inventory_df
        WHERE ds = '${today}'
        ) a
    INNER JOIN 
        material_raplace b
    ON a.material_code = b.material_code
    GROUP BY 
        a.shop_id,b.material_group_id
    )

INSERT OVERWRITE TABLE alg_prd.dwd_seal_stock_scm_inventory_df PARTITION (ds = '${today}')
SELECT 
    c.id,c.shop_code,c.shop_name,a.shop_id,c.province_name,c.province_code,c.city_name,c.city_code
    ,c.depots_name,c.depots_code,b.material_code,b.material_name,
    NVL(c.material_unit_code,sap_unit_code),NVL(c.material_unit,sap_unit_name),c.goods_name,c.goods_code,c.open_time
    ,a.total_inventory / b.conversion_scale AS total_inventory
    ,a.surplus_available_stock / b.conversion_scale AS surplus_available_stock
    ,a.available_stock / b.conversion_scale AS available_stock
    ,a.loss_inventory / b.conversion_scale AS loss_inventory
    ,a.differences_inventory / b.conversion_scale AS differences_inventory
    ,c.refund_lock_inventory,c.seal_order_lock_inventory,c.refund_inventory,c.status,c.dr,c.creator,c.modifier,c.create_time,c.update_time,
    c.mapping_goods_py_full,c.mapping_goods_py_short,c.version 
FROM 
    main_material a 
INNER JOIN
    material_raplace b  
ON  a.material_group_id = b.material_group_id
LEFT JOIN 
    alg_prd.dwd_seal_stock_scm_inventory_df c 
ON  a.shop_id = c.shop_id AND b.material_code = c.material_code
AND c.ds = '${today}'
UNION 
SELECT 
    a.id,a.shop_code,a.shop_name,a.shop_id,a.province_name,a.province_code,a.city_name
    ,a.city_code,a.depots_name,a.depots_code,a.material_code,a.material_name,
    a.material_unit_code,a.material_unit,a.goods_name,a.goods_code,a.open_time
    ,CAST(IF(a.total_inventory < 0,0,a.total_inventory) AS DOUBLE ) AS total_inventory
    ,CAST(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock) AS DOUBLE ) AS surplus_available_stock
    ,CAST(IF(a.available_stock < 0,0,a.available_stock) AS DOUBLE ) AS available_stock
    ,CAST(IF(a.loss_inventory < 0,0,a.loss_inventory) AS DOUBLE ) AS loss_inventory
    ,CAST(IF(a.differences_inventory < 0,0,a.differences_inventory) AS DOUBLE ) AS differences_inventory
    ,a.refund_lock_inventory,a.seal_order_lock_inventory,a.refund_inventory,a.status,a.dr,a.creator,a.modifier,a.create_time,a.update_time,
    a.mapping_goods_py_full,a.mapping_goods_py_short,a.version 
FROM 
    alg_prd.dwd_seal_stock_scm_inventory_df a  
LEFT JOIN 
    material_raplace b  
ON  a.material_code = b.material_code
WHERE a.ds = '${today}'
AND NVL(b.material_group_id,'X') = 'X'
;
