--odps sql 
--********************************************************************--
--创建时间:2022-12-12 13:49:35
--创建者:刘杰 
--所属主题：算法域
--功能说明：保证同一个菜 在每个门店的分类一致，且与历史分类一致
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--初始化数据
-- WITH dish AS 
--     (SELECT 
--         mdm_dish_id,store_code,dish_code,dish_name,dish_unicode,dish_show_name,standard_code,standard_name,dish_type
--         ,is_sale,is_delete
--     FROM 
--         cmdm.dim_itm_dish 
--     WHERE ds = '20221225' AND dish_type IN ('1','2')
--     )
-- ,dish_type AS 
--     (SELECT 
--         dish_unicode,dish_type_parent_name,dish_type_children_code,dish_type_parent_code, dish_type_children_name
--     FROM 
--         (SELECT 
--             dish_unicode,dish_type_parent_name,dish_type_children_code,dish_type_parent_code, dish_type_children_name
--             ,ROW_NUMBER() OVER(PARTITION BY dish_unicode ORDER BY is_delete,is_sale DESC,dish_type_parent_code,dish_type_children_code) 
--             AS rn
--         FROM 
--             cmdm.dim_itm_dish 
--         WHERE ds = '20221225' AND dish_type IN ('1','2')
--          AND dish_unicode IS NOT NULL 
--          AND dish_unicode <> ''
--         )
--     WHERE 
--         rn = 1
--     )
-- INSERT OVERWRITE TABLE alg_prd.dwd_forecast_itm_dish_df PARTITION (ds = '20221225')
-- SELECT 
--     a.mdm_dish_id,a.store_code,a.dish_code,a.dish_name,a.dish_unicode,a.dish_show_name,a.standard_code,a.standard_name
--     ,b.dish_type_parent_code,b.dish_type_parent_name,b.dish_type_children_code,b.dish_type_children_name,is_sale,is_delete
--     ,GETDATE()
--     ,GETDATE()
-- FROM 
--     dish a 
-- INNER JOIN 
--     dish_type b 
-- ON a.dish_unicode = b.dish_unicode
-- ;



WITH dish AS 
    (SELECT 
        mdm_dish_id,store_code,dish_code,dish_name,dish_unicode,dish_show_name,standard_code,standard_name,dish_type
        ,is_sale,is_delete
    FROM 
        cmdm.dim_itm_dish 
    WHERE ds = '${bizdate}' AND dish_type IN ('1','2')
    )
,dish_type AS 
    (SELECT 
        dish_unicode,dish_type_parent_name,dish_type_children_code,dish_type_parent_code, dish_type_children_name
    FROM 
        (SELECT 
            dish_unicode,dish_type_parent_name,dish_type_children_code,dish_type_parent_code, dish_type_children_name
            ,ROW_NUMBER() OVER(PARTITION BY dish_unicode ORDER BY is_delete,is_sale DESC,dish_type_parent_code,dish_type_children_code) 
            AS rn
        FROM 
            cmdm.dim_itm_dish 
        WHERE ds = '${bizdate}' AND dish_type IN ('1','2')
         AND dish_unicode IS NOT NULL 
         AND dish_unicode <> ''
        )
    WHERE 
        rn = 1
    )
,dish_type1 AS 
    (SELECT dish_unicode,dish_type_children_code,dish_type_children_name,dish_type_parent_code,dish_type_parent_name
    FROM 
        alg_prd.dwd_forecast_itm_dish_df 
    WHERE ds = '${yesterday}'
    GROUP BY dish_unicode,dish_type_children_code,dish_type_children_name,dish_type_parent_code,dish_type_parent_name
    )
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_itm_dish_df PARTITION (ds = '${bizdate}')
SELECT 
    a.mdm_dish_id,a.store_code,a.dish_code,a.dish_name,a.dish_unicode,a.dish_show_name,a.standard_code,a.standard_name
    ,NVL(c.dish_type_parent_code,b.dish_type_parent_code),NVL(c.dish_type_parent_name,b.dish_type_parent_name)
    ,NVL(c.dish_type_children_code,b.dish_type_children_code),NVL(c.dish_type_children_name,b.dish_type_children_name),is_sale,is_delete
    ,GETDATE()
    ,GETDATE()
FROM 
    dish a 
INNER JOIN 
    dish_type b 
ON a.dish_unicode = b.dish_unicode
LEFT JOIN 
    dish_type c
ON a.dish_unicode = c.dish_unicode
WHERE a.mdm_dish_id NOT IN     
    (SELECT mdm_dish_id FROM alg_prd.dwd_forecast_itm_dish_df WHERE ds = '${yesterday}')
UNION ALL 
SELECT 
    a.mdm_dish_id,a.store_code,a.dish_code,b.dish_name,a.dish_unicode,b.dish_show_name,a.standard_code,a.standard_name
    ,a.dish_type_parent_code,a.dish_type_parent_name
    ,a.dish_type_children_code,a.dish_type_children_name
    ,b.is_sale,b.is_delete
    ,a.cr_time
    ,GETDATE()
FROM 
alg_prd.dwd_forecast_itm_dish_df a 
LEFT JOIN 
    dish b 
ON a.mdm_dish_id = b.mdm_dish_id
WHERE 
    a.ds = '${yesterday}'
;