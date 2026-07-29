--odps sql 
--********************************************************************--
--create time:2025-09-30 11:15:41
--********************************************************************--
create table if not EXISTS argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df(
    shop_code STRING comment "门店code",
    shop_id STRING comment "门店id",
    material_code STRING comment "物料code",
    material_unit_code STRING comment "物料单位code",
    surplus_available_stock DOUBLE comment "剩余可用库存",
    available_stock DOUBLE comment "可用库存"
)comment '库存表替换物料集求和'
PARTITIONED BY
(
  ds string comment '日期'
);

WITH table1 as (
    SELECT
        id,
        shop_id,
        shop_name,
        shop_code,
        material_code,
        material_name,
        material_unit,
        material_unit_code,
        change_amount,
        old_amount,
        new_amount,
        change_type,
        change_type_name,
        change_time,
        extend_item_id,
        platform,
        create_time,
        update_time,
        dish_info,
        dish_num,
        surplus_available_stock,
        refund_lock_inventory,
        seal_order_lock_inventory,
        dish_id,
        dish_bom_detail_id,
        ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
    FROM udi.src_chain_scm_material_change_record_hi
    WHERE ds = max_pt('udi.src_chain_scm_material_change_record_hi') and   -- 等于业务日期，其实是最新数据
        create_time< TO_DATE(${todayhh}, 'yyyymmddhh')  -- 必须小于小时快照
    ORDER BY id DESC 
),
table2 as (
    SELECT shop_code,shop_id,material_code,surplus_available_stock,refund_lock_inventory, 
        seal_order_lock_inventory,change_time,material_unit_code,material_name,material_unit
    from table1 where rn=1
),
table3 as (
    select * 
    from argo_2.src_seal_stock_scm_inventory_day_di 
    WHERE ds=${today}
),
table4 as (
    select shop_code,material_code,surplus_available_stock,
        round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
        'change_recode' as source,change_time,material_unit_code,shop_id,material_name,material_unit 
    from table2
    union 
    select shop_code,material_code,surplus_available_stock,
        available_stock,
        'inventory' as source,update_time as change_time,material_unit_code,shop_id,material_name,material_unit 
    from table3 a 
    WHERE 
        not EXISTS (SELECT 1 from table2 b where a.shop_id=b.shop_id and a.material_code=b.material_code)
),
inventory_8 AS(
    SELECT 
        shop_code,
        material_code,
        surplus_available_stock,
        available_stock,
        source,
        change_time,
        material_unit_code,
        shop_id 
    FROM table4
)
,material_raplace AS 
    (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    )
,main_material AS (
    SELECT 
        a.shop_id,b.material_group_id
        ,SUM(IF(a.surplus_available_stock < 0,0,a.surplus_available_stock)*b.conversion_scale) AS surplus_available_stock
        ,SUM(IF(a.available_stock < 0,0,a.available_stock)*b.conversion_scale) AS available_stock
    FROM inventory_8 a
    INNER JOIN material_raplace b
    ON a.material_code = b.material_code
    GROUP BY 
        a.shop_id,b.material_group_id
)

insert overwrite table argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_df PARTITION (ds = '${today}')
SELECT 
    c.shop_code,
    a.shop_id,
    b.material_code,
    NVL(c.material_unit_code,sap_unit_code) as material_unit_code,
    a.surplus_available_stock / b.conversion_scale AS surplus_available_stock,
    a.available_stock / b.conversion_scale AS available_stock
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