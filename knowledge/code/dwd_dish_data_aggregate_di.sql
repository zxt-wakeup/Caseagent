


--- 菜品聚合
INSERT OVERWRITE TABLE alg_prd.dwd_dish_data_aggregate_di PARTITION(ds='${today}')

WITH filtered_data AS (
    SELECT 
        store_code,
        material_code,
        dish_unicode,
        is_sale,is_delete,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code ORDER BY RAND()) AS rn
    FROM 
        alg_prd.dwd_dish_status_df
    WHERE 
        ds = ${bizdate}
        AND is_sale = 'Y'
        AND is_delete = 'N'
),
random_data AS (
    SELECT 
        store_code,
        material_code,
        dish_unicode,
        is_sale,
        is_delete,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code ORDER BY RAND()) AS rn
    FROM 
        alg_prd.dwd_dish_status_df a
    WHERE 
        ds = ${bizdate}
        AND (is_sale != 'Y' OR is_delete != 'N')
        and not EXISTS (select 1 from filtered_data b WHERE a.store_code=b.store_code and a.material_code=b.material_code)
),
final_data AS (
    SELECT 
        store_code,
        material_code,
        dish_unicode,
        is_sale,
        is_delete
    FROM 
        filtered_data
    WHERE 
        rn = 1
    UNION ALL
    SELECT 
        store_code,
        material_code,
        dish_unicode,
        is_sale,
        is_delete
    FROM 
        random_data
    WHERE 
        rn = 1
),

-- temp_json_data AS(
-- SELECT
--     store_code,
--     material_code,
--         to_json(named_struct(
--             'dish_unicode', dish_unicode,
--             'is_sale', is_sale,
--             'is_delete', is_delete
--         )
--     ) AS json_data
-- FROM
--     -- (select * from alg_prd.dwd_dish_status_df WHERE ds =${bizdate}
--     --     and is_sale='Y' and is_delete='N')
--      (select * from final_data)),
-- temp_json_data2 as (
--     select store_code,material_code,
--     to_json(named_struct('dish_status',
--         COLLECT_LIST(json_data)))
--         AS dish_status from temp_json_data GROUP BY store_code,material_code
-- ),
temp_json_data2 as (
    SELECT
    store_code,
    material_code,
    to_json(
        named_struct(
            'dish_status',
            COLLECT_LIST(
                named_struct(      -- 直接在内层构建结构体
                    'dish_unicode', dish_unicode,
                    'is_sale', is_sale,
                    'is_delete', is_delete
                )
            )
        )
    ) AS dish_status
FROM final_data
GROUP BY store_code, material_code
),
intellgient_ordeing_dish_status as
(
  select a.store_code,material_code,dish_status,b.pos_store_id from temp_json_data2 a 
        left join(SELECT
                store_code,
                pos_store_id
                FROM cmdm.dim_pub_store_basic
                WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) b 
                on a.store_code=b.store_code 
)
SELECT * from intellgient_ordeing_dish_status; 


---

--
-- select COUNT(1) from(select store_code,material_code  FROM 
--         alg_prd.dwd_dish_status_df a
--     WHERE 
--         ds = ${bizdate} GROUP BY store_code,material_code);

-- SELECT
--   store_code,
--   material_code,
--   json_data,
--   pos_store_id,
--   ds
--  FROM alg_prd.dwd_dish_data_aggregate_di
--  WHERE ds = '20250321';