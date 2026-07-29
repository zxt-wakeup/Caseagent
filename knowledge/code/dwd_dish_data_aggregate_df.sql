--odps sql 
--********************************************************************--
--create time:2025-10-21 13:43:49
--********************************************************************--
create table if not EXISTS argo_2.dwd_dish_data_aggregate_df(
    pos_store_id STRING comment 'pos门店id',
    store_code STRING comment '门店编码',
    material_code STRING comment '物料编码',
    json_data STRING comment '菜品'
)
COMMENT '菜品结果聚合'
PARTITIONED BY
(
  ds string comment '日期'
)
LIFECYCLE 300
;


WITH filtered_data AS (
    SELECT 
        pos_store_id,
        material_code,
        dish_unicode,
        is_sale,is_delete,
        ROW_NUMBER() OVER (PARTITION BY pos_store_id, material_code ORDER BY RAND()) AS rn
    FROM argo_2.dwd_dish_status_df
    WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
        AND is_sale = 'Y'
        AND is_delete = 'N'
),
random_data AS (
    SELECT 
        pos_store_id,
        material_code,
        dish_unicode,
        is_sale,
        is_delete,
        ROW_NUMBER() OVER (PARTITION BY pos_store_id, material_code ORDER BY RAND()) AS rn
    FROM argo_2.dwd_dish_status_df a
    WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
        AND (is_sale != 'Y' OR is_delete != 'N')
        and not EXISTS (select 1 from filtered_data b WHERE a.pos_store_id=b.pos_store_id and a.material_code=b.material_code)
),
final_data AS (
    SELECT 
        pos_store_id,
        material_code,
        dish_unicode,
        is_sale,
        is_delete
    FROM filtered_data
    WHERE rn = 1
    UNION ALL
    SELECT 
        pos_store_id,
        material_code,
        dish_unicode,
        is_sale,
        is_delete
    FROM random_data
    WHERE rn = 1
),
temp_json_data2 as (
    SELECT
        pos_store_id,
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
    GROUP BY pos_store_id, material_code
),
intellgient_ordeing_dish_status as(
  select b.store_code store_code,material_code,dish_status,a.pos_store_id pos_store_id
    from temp_json_data2 a 
    left join(
    SELECT
        store_code,
        pos_store_id
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds =MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b 
    on a.pos_store_id=b.pos_store_id 
)


--- 菜品聚合
INSERT OVERWRITE TABLE argo_2.dwd_dish_data_aggregate_df PARTITION(ds='${today}')
SELECT pos_store_id,
    store_code,
    material_code,
    dish_status
from intellgient_ordeing_dish_status
;

