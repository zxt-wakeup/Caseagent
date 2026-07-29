---- 
-- with replace_material AS (
--     SELECT
--         material_code,MAX(material_group_id) AS material_replace_code
--     FROM argo_2.src_jxc_scm_material_group_relation_df
--     WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
--         AND dr = 'N'
--     GROUP BY material_code
-- )
-- ,inventory_count_two_old_re AS (
--     SELECT
--          t1.shop_id
--         ,MAX(t1.inventory_date) AS inventory_date
--         ,t1.material_replace_code
--         ,sum(cast(t2.change_amount as DOUBLE)) as change_amount
--     FROM (
--         SELECT 
--             shop_id
--             ,inventory_date
--             ,material_replace_code
--         FROM (
--             SELECT 
--                 a.shop_id
--                 ,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) AS inventory_date
--                 ,b.material_replace_code
--                 ,ROW_NUMBER() OVER (PARTITION BY a.shop_id,b.material_replace_code ORDER BY SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) DESC) rn 
--             FROM udi.ods_chain_scm_inventory_count_details_df a
--             JOIN replace_material b  
--               ON a.material_code = b.material_code
--             WHERE a.ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
--             GROUP BY a.shop_id,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8),b.material_replace_code
--         )
--         WHERE rn <= 2
--     ) t1
--     JOIN (
--         SELECT 
--              a.shop_id
--             ,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) AS inventory_date
--             ,a.material_code
--             ,b.material_replace_code
--             ,cast(a.change_amount*NVL(b.conversion_scale,1) as DOUBLE) as change_amount
--         FROM udi.ods_chain_scm_inventory_count_details_df AS a
--         JOIN (SELECT  material_group_id AS material_replace_code,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
--                 FROM    argo_2.src_jxc_scm_material_group_relation_df
--                 WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
--                 AND     dr = 'N'
--             ) b  
--           ON a.material_code = b.material_code
--         WHERE a.ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
--     ) t2
--     ON t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_replace_code=t2.material_replace_code
--     group by t1.shop_id,t1.material_replace_code 
-- )
-- select * from inventory_count_two_old;
with replace_material AS (
    SELECT
        material_code,MAX(material_group_id) AS material_replace_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
    GROUP BY material_code
)
SELECT 
    a.shop_id
    ,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) AS inventory_date
    ,b.material_replace_code
    ,SUM(CAST(a.change_amount * NVL(c.conversion_scale, 1) AS DOUBLE)) AS daily_change_amount
FROM udi.ods_chain_scm_inventory_count_details_df a
JOIN replace_material b  
    ON a.material_code = b.material_code
JOIN (SELECT  material_group_id AS material_replace_code,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
) c  
ON a.material_code = c.material_code AND b.material_replace_code = c.material_replace_code
WHERE a.ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
GROUP BY a.shop_id,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8),b.material_replace_code;
---

----
WITH replace_material AS (
    SELECT
        material_code,
        MAX(material_group_id) AS material_replace_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N' 
        -- and material_code= '3013659'
    GROUP BY material_code
),
daily_inventory_summary AS (
    SELECT 
        a.shop_id,
        SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8) AS inventory_date,
        a.material_code,
        b.material_replace_code,
        a.change_amount,
        c.conversion_scale
        -- SUM(CAST(a.change_amount * NVL(c.conversion_scale, 1) AS DOUBLE)) AS daily_change_amount
    FROM udi.ods_chain_scm_inventory_count_details_df a
    JOIN replace_material b ON a.material_code = b.material_code
    LEFT JOIN (
        SELECT 
            material_group_id AS material_replace_code,
            material_code,
            CAST(conversion_scale AS DOUBLE) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
    ) c ON a.material_code = c.material_code 
        AND b.material_replace_code = c.material_replace_code
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df') and b.material_replace_code='60280' and a.shop_id = '683D24F9C82DB5DB000163E32A492010'
    and SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8)>'20260128'
)
select * from daily_inventory_summary;
,
recent_two_days AS (
    SELECT 
        shop_id,
        material_replace_code,
        inventory_date,
        daily_change_amount,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_replace_code 
            ORDER BY inventory_date DESC
        ) AS date_rank
    FROM daily_inventory_summary
),
inventory_count_two_old_re AS (
    SELECT
        shop_id,
        material_replace_code,
        max(inventory_date) as inventory_date,
        SUM(daily_change_amount) AS change_amount
    FROM recent_two_days
    WHERE date_rank <= 2
    GROUP BY shop_id, material_replace_code
)
SELECT * FROM inventory_count_two_old_re where shop_id='41556795AEE10E8F000163E06628F020' and material_replace_code = 40065;




---
SELECT shop_id,shop_name,shop_code  
FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20260204'  GROUP BY shop_id,shop_name,shop_code ;