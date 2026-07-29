--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=argo_2.ads_material_recommend_num_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.src_aidish_pro_bom_area_df
--odps sql 
--********************************************************************--
--create time:2025-10-31 15:33:04
--********************************************************************--
--除本品外的替换物料订货状态
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.dwd_algo_material_relate_order_status_df(
--     pos_store_id STRING comment 'pos门店id',
--     store_code STRING comment '门店编码',
--     bp_material_code STRING comment '本品物料编码',
--     type_1 STRING comment '替换物料正常开货状态',
--     type_2 STRING comment '替换物料未正常开货状态',
--     type_3 STRING comment '替换物料未开货状态',
--     data_status STRING comment '总结替换物料开货状态'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='除本品外的替换物料订货状态') 
-- LIFECYCLE 37230
-- ;


with relate_id AS (
    SELECT 
        store_code
        ,bom_relate.pos_store_id
        ,relate.bom_relate_id_b bom_relate_id
        ,relate.material_code
        ,relate.dish_unicode
        ,relate.materia_relate_id
    FROM (
        SELECT pos_store_id,store_code,dish_code,bom_relate_id
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
    ) bom_relate
    INNER JOIN (
        SELECT a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
            ,a.bom_relate_id_b,a.materia_relate_id,a.material_code,a.material_name_b,a.standard_name
            ,a.standard_relate_id,a.stock_usage,a.stock_unit,a.stock_unit_code,a.dish_unicode,a.priority
        FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
        WHERE ds='${todayhh}'
    ) relate
    ON  bom_relate.bom_relate_id = relate.bom_relate_id
    -- WHERE bom_relate.rn = 1
),
is_sale_dish_relate_id as (
    SELECT 
        a.store_code,a.pos_store_id,a.bom_relate_id,a.material_code,a.dish_unicode,a.materia_relate_id
    FROM relate_id a 
    INNER JOIN (
        SELECT dish_unicode,pos_store_id
        from cmdm.dim_itm_dish
        where ds=MAX_PT('cmdm.dim_itm_dish')
            and dish_unicode is not null 
            and dish_unicode<>''
            and is_delete='N'  
            AND is_sale='Y' 
            and dish_name NOT  LIKE '%测试%'
        GROUP BY dish_unicode,pos_store_id
        union 
        select dish_unicode,shop_id as pos_store_id
        from argo_2.ads_yc_store_dish_df
        where ds = max_pt('argo_2.ads_yc_store_dish_df')
            and dish_unicode is not null 
            and dish_unicode<>''
            and eff_status=1
            and state=1
            and dish_name NOT  LIKE '%测试%'
        group by dish_unicode,shop_id
    ) b 
    ON a.dish_unicode = b.dish_unicode 
        and a.pos_store_id = b.pos_store_id
),
dish_bom as (
    SELECT 
        t1.store_code,
        t1.pos_store_id,
        t1.material_code bp_material_code,
        t2.material_code relate_material_code
    FROM is_sale_dish_relate_id t1
    LEFT JOIN is_sale_dish_relate_id t2 
    ON t1.bom_relate_id = t2.bom_relate_id 
        AND t1.pos_store_id = t2.pos_store_id
        and t1.materia_relate_id = t2.materia_relate_id
        AND t1.material_code <> t2.material_code
    WHERE t2.material_code IS NOT NULL
    GROUP BY t1.store_code,
        t1.pos_store_id,
        t1.material_code,
        t2.material_code
)

insert overwrite table argo_2.dwd_algo_material_relate_order_status_df PARTITION (ds = '${todayhh}')
SELECT 
    a.pos_store_id,a.store_code,bp_material_code,
    count(distinct case when b.status=0 then b.material_code end) AS type_1,
    count(distinct case when b.status=1 then b.material_code end) AS type_2,
    SUM(case when b.material_code is null then 1 else 0 end) AS type_3,
    case when count(distinct case when b.status=0 then b.material_code end)>0 then 'bom物料集下的其他物料开货'
        when count(distinct case when b.status in (1,2) then b.material_code end)>0 then 'bom物料集下的其他物料未正常开货'
        when SUM(case when b.material_code is null then 1 else 0 end)>0 then 'bom物料集下的其他物料未配置智能开货'
    else '替换物料的其他状态' END data_status
FROM dish_bom a
LEFT JOIN (
    SELECT shopid as pos_store_id,store_code,material_code,status
    FROM  argo_2.ads_material_recommend_num_di AS a
    WHERE a.ds = 'result'
) b 
ON a.relate_material_code = b.material_code 
    AND a.pos_store_id = b.pos_store_id
GROUP BY a.pos_store_id,a.store_code,bp_material_code
;