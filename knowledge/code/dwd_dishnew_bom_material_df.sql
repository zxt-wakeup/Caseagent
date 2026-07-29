--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_material_relate_priority_df
--odps sql 
--********************************************************************--
--create time:2025-10-20 10:14:01
--********************************************************************--
--create table if not EXISTS argo_2.dwd_dishnew_bom_material_df(
--    store_code STRING COMMENT '门店编码',
--    material_code STRING COMMENT '物料编码',
--    material_name STRING COMMENT '物料名称',
--    is_type STRING COMMENT '新品类型(有历史销量:1;有对标品:2;纯新品:3)',
--    if_buffer STRING COMMENT '是否手工buffer',
--    pos_store_id STRING COMMENT 'pos门店id'
--)
--COMMENT '物料新品表'
--PARTITIONED BY
--(
--  ds string comment '日期'
--)
--;

WITH md AS (
    SELECT store_code,pos_store_id,store_name,NVL(city_code,1) AS city_id,1 AS cou
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    and nation_code = 'CHN'
),
tb_fgd AS (
    SELECT pos_store_id,
        store_code,
        dish_code,
        material_code,
        material_name,
        standard_name,
        stock_usage,
        stock_unit_code,
        stock_unit,
        dish_unicode,
        standard_relate_id,
        materia_relate_id,
        priority
    FROM (
        SELECT a.pos_store_id,
            a.store_code,
            a.dish_code,
            b.material_code,
            b.material_name,
            b.standard_name,
            b.stock_usage,
            b.stock_unit_code,
            b.stock_unit,
            b.dish_unicode,
            b.standard_relate_id,
            materia_relate_id,
            priority,
            ROW_NUMBER() OVER(PARTITION BY a.pos_store_id, dish_unicode, b.material_code ORDER BY CAST(b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT pos_store_id,
                store_code,
                bom_relate_id,
                dish_code
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a
        INNER JOIN (
            SELECT bom_relate_id,
                materia_relate_id,
                material_code,
                material_name,
                standard_name,
                standard_relate_id,
                stock_usage,
                stock_unit,
                stock_unit_code,
                dish_unicode,
                priority
            FROM udi.src_aidish_pro_bom_stock_consume_df
            WHERE ds = '${bizdate}'
                AND status = 'Y'
                AND dr = 'N'
        ) b
        ON a.bom_relate_id = b.bom_relate_id
    )
   WHERE rn1 = 1
)

INSERT OVERWRITE TABLE argo_2.dwd_dishnew_bom_material_df PARTITION(ds = '${todayhh}')
SELECT a.store_code,
    b.material_code,
    MAX(b.material_name) AS material_name,
    MIN(CASE
            -- WHEN EXISTS (SELECT store_code, material_code
            --         FROM argo_2.src_feishu_dwd_dish_new_df AS tt
            --     WHERE ds = '${today}'
            --         AND mat_qty > 0) THEN
            -- 0
            WHEN calc_log LIKE '新品预测1%' THEN
            1
            WHEN calc_log LIKE '新品预测2%' THEN
            3
            WHEN calc_log LIKE '新品预测3%' THEN
            2
            ELSE
            NULL
        END
    ) AS is_type,
    '0' AS if_buffer,
    a.pos_store_id
FROM (
    select *
    from argo_2.dwd_dish_new_final_df
    where ds = '${bizdate}'
) a
JOIN tb_fgd b
ON a.pos_store_id = b.pos_store_id
    AND a.dish_unicode = b.dish_unicode
JOIN (
    select *
    from argo_2.dwd_material_relate_priority_df
    where ds = MAX_PT('argo_2.dwd_material_relate_priority_df')
        and rn = 1
) c
ON  c.pos_store_id = a.pos_store_id
    AND c.materia_relate_id = b.materia_relate_id
    AND c.material_code = b.material_code
JOIN (
    select pos_store_id,dish_unicode
    from cmdm.dim_itm_dish
    where ds = max_pt('cmdm.dim_itm_dish')
    AND is_sale = 'Y'
    AND is_delete = 'N'
    group by pos_store_id,dish_unicode
    union 
    select shop_id as pos_store_id,dish_unicode
    from argo_2.ads_yc_store_dish_df
    where ds=max_pt('argo_2.ads_yc_store_dish_df')
    and eff_status=1 and state=1
    group by shop_id,dish_unicode
) d
ON d.pos_store_Id = a.pos_store_id
    AND d.dish_unicode = a.dish_unicode
GROUP BY a.pos_store_id,a.store_code, b.material_code
;
