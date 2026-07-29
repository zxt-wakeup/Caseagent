-- WITH
-- store_org AS (
--     SELECT  store_code
--             ,store_name
--             ,pos_store_id
--             ,customer_code
--             ,city_code
--             ,city_name
--     FROM    (
--                 SELECT  store_code
--                         ,store_name
--                         ,pos_store_id
--                         ,customer_code
--                         ,city_code
--                         ,city_name
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY customer_code
--                             ORDER BY store_code
--                                     ,pos_store_id
--                         ) AS rn
--                 FROM    argo_2.ads_algo_gyl_base_organization_day_df
--                 WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
--                 AND     customer_code IS NOT NULL
--             ) t
--     WHERE   rn = 1
-- )
-- -- select * from store_org where pos_store_id = 'DE782019A8000000C17800000014000C'
-- ,material_group_base AS (
--     SELECT DISTINCT
--         material_code
--         ,material_name,
--         material_group_id
--     FROM argo_2.src_jxc_scm_material_group_relation_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND dr = 'N'
--     and material_group_id = 40156
-- )
-- -- select * from material_group_base



-- ,order_item_line AS (
--     SELECT  sap_product_code AS material_code
--             ,customer_code
--             ,create_time
--             ,price
--             ,storage_prop
--             ,unit_no
--             ,max(unit_name) as unit_name
--     FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
--     WHERE   ds = '${today}'
--     AND     REPLACE(SUBSTR(create_time, 1, 10), '-', '') > TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'),-30,'dd'),'yyyymmdd') --最近30天的开货单
--     AND     hh IN (11, 20)
--     AND     item_status <> 'cancel'
--     AND     customer_code IS NOT NULL
--     AND     sap_product_code IS NOT NULL
--     and customer_code = '0N50000139'
--     -- and sap_product_code in (select material_code from material_group_base)
--     GROUP BY sap_product_code
--              ,customer_code
--              ,create_time
--              ,price
--              ,storage_prop
--              ,unit_no
-- )

-- select a.*, b.material_name, b.material_group_id from order_item_line a 
-- inner join material_group_base b 
-- on a.material_code = b.material_code
-- ;


-- with 
-- material_group_base AS (
--     SELECT DISTINCT
--         material_code
--         ,material_name,
--         material_group_id
--     FROM argo_2.src_jxc_scm_material_group_relation_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND dr = 'N'
--     and material_group_id = 40156
-- )

-- , unit_base as (
--     select distinct material_code, material_unit_code, unit_molecule, unit_denominator
--     FROM  argo_2.dwd_jxc_scm_material_unit_base_df
--     WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
-- )

-- select a.*, b.material_name, b.material_group_id, c.unit_molecule, c.unit_denominator 
-- from argo_2_dev.dwd_jxc_order_store_material_price_df a 
-- inner join material_group_base b 
-- on a.material_code = b.material_code
-- left join unit_base c 
-- on a.material_code = c.material_code
-- and a.unit_no = c.material_unit_code
-- where a.ds = '${bizdate}'
-- and a.customer_code = '0N50000139'

-- ;


WITH dish_status AS (
    SELECT distinct material_code, pos_store_id 
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
    and dish_unicode <> '0000000000'
)

--- 过滤条件2:门店bizdate最近30日有订货
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base_raw AS (
    SELECT b.customer_code,
        b.create_time,
        a.sap_product_code
    FROM (SELECT order_code,
            sap_product_code,
            max(create_time) as create_time
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND item_status <> 'cancel'
        GROUP BY order_code, sap_product_code
    ) a
    INNER JOIN (SELECT order_code,
            customer_code,
            create_time,
            delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND order_status <> 'cancel'
          AND create_time <= delivery_date
          and customer_code = '0N50000139'
    ) b
        ON a.order_code = b.order_code
)

,store_base AS (
    SELECT DISTINCT customer_code,pos_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      and customer_code = '0N50000139'
)

,shop_order_base AS (
    SELECT
        b.pos_store_id,
        a.sap_product_code AS material_code
    FROM shop_order_base_raw a
    inner JOIN store_base b
    ON a.customer_code = b.customer_code
    WHERE REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    GROUP BY b.customer_code, b.pos_store_id, a.sap_product_code
)

, table1 as (
    select * from argo_2.dwd_jxc_store_material_data_base_df 
    where ds = '${bizdate}'
    and customer_code = '0N50000139'
    and material_group_id = 40156
)

select * from table1  a 
inner join shop_order_base b 
on a.pos_store_id = b.pos_store_id
and a.material_code = b.material_code 





-- ,customer_material_base AS (
--     SELECT  customer_code
--             ,material_code
--     FROM    order_item_line
--     GROUP BY customer_code
--              ,material_code
-- )
-- ,customer_material_price AS (
--     SELECT  customer_code
--             ,material_code
--             ,price
--             ,create_time
--             ,unit_no
--     FROM    (
--                 SELECT  customer_code
--                         ,material_code
--                         ,price
--                         ,create_time
--                         ,unit_no
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY customer_code, material_code
--                             ORDER BY create_time DESC
--                         ) AS rn
--                 FROM    order_item_line
--                 WHERE   (storage_prop <> 3 OR storage_prop IS NULL)
--                 AND     price is not null 
--             ) t
--     WHERE   rn = 1
-- )

-- ,customer_material_unit_price AS (
--     select cmp.customer_code
--             ,cmp.material_code
--             ,cmp.price
--             ,cmp.create_time
--             ,cmp.unit_no
--             ,ROUND(cmp.price * b.unit_denominator / b.unit_molecule,4) AS base_unit_price
--     FROM customer_material_price cmp
--     left join (
--         select distinct material_code, material_unit_code, unit_molecule, unit_denominator
--         FROM  argo_2.dwd_jxc_scm_material_unit_base_df
--         WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
--     ) b 
--     ON cmp.unit_no = b.material_unit_code
--     AND cmp.material_code = b.material_code
-- )