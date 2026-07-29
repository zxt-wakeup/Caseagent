--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--@exclude_input=argo_2.bom_bmd_di
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.src_aidish_pro_bom_area_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-18 15:16:53
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with d_bom as (
    SELECT 
        b.pos_store_id,b.store_code,b.store_old_code,a.bom_relate_id,a.dish_code,a.area_type,bom_type,bom_sort,
        rank() OVER(PARTITION BY b.pos_store_id,b.store_code,a.dish_code ORDER BY a.area_type DESC) rn 
    FROM (
        SELECT 
            area_code,area_name,bom_relate_id,dish_code,area_type,'X' AS flag,bom_type,bom_sort
            --测试表
        --from alg_prd.src_aidish_pro_bom_area_df_test b
        --where ds = max_pt('alg_prd.src_aidish_pro_bom_area_df_test')
        --线上表
        FROM udi.src_aidish_pro_bom_area_df b
        WHERE ds = MAX_PT ('udi.src_aidish_pro_bom_area_df')
            AND change_status = "1" 
            AND channel_code IN ('SFWM','POS','315') --新增门店类型需扩充
            AND dr = 'N'
            AND NOT EXISTS (
                SELECT 'X'
                FROM(
                    SELECT dish_code 
                    FROM cmdm.dim_itm_dish 
                    WHERE ds = MAX_PT('cmdm.dim_itm_dish') 
                        AND dish_name LIKE '%测试%' 
                    GROUP BY dish_code
                    union 
                    SELECT dish_code
                    FROM argo_2.ads_yc_store_dish_df
                    WHERE ds = MAX_PT('argo_2.ads_yc_store_dish_df')
                    AND dish_name LIKE '%测试%'
                    GROUP BY dish_code
                ) a
                WHERE a.dish_code = b.dish_code
            ) 
    ) a 
    INNER JOIN (
        SELECT 
            store_code,store_old_code,t1.pos_store_id,store_name,NVL(city_code,1) AS city_id,1 AS cou,'X' AS flag
        FROM argo_2.ads_algo_gyl_base_organization_day_df t1
        -- inner join (
        --     select pos_store_id
        --     from argo_2.dwd_jxc_store_material_base_df 
        --     where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        --     group by pos_store_id
        -- ) t2
        -- on t1.pos_store_id = t2.pos_store_id
        where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b 
    ON a.flag = b.flag
    AND ((a.area_code = b.pos_store_id AND a.area_type = 3) OR (a.area_code = b.city_id AND a.area_type = 2) OR (IF(a.area_code = '',1,1) = b.cou AND a.area_type = 1) )
),
bom_m as (
    select pos_store_id,store_code,store_old_code,dish_code,a.bom_relate_id,material_code,material_name,bom_sort
    from (
        select pos_store_id,store_code,store_old_code,bom_relate_id,dish_code,area_type,bom_type,bom_sort
        from d_bom
        --where bom_type <> 1
        --测试表
        --WHERE pos_store_id IN (SELECT pos_store_id FROM argo_2_dev.bom_bmd_di where ds > 0) --白名单
        --线上表
        WHERE pos_store_id IN (SELECT shop_id FROM argo_2.src_feishu_bom_store_df where ds = MAX_PT('argo_2.src_feishu_bom_store_df')) --白名单
        
        and rn = 1
    ) a
    INNER JOIN (
        SELECT 
            bom_relate_id_b AS bom_relate_id,material_code,material_name_b AS material_name
        FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
        WHERE ds = Max_pt('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
    ) b
    ON  a.bom_relate_id = b.bom_relate_id
),
bom_label as (
    SELECT DISTINCT material_code
    --测试表
    --from alg_prd.src_jxc_scm_material_configuration_item_df_test
    --where ds = max_pt('alg_prd.src_jxc_scm_material_configuration_item_df_test')
    --线上表
    FROM argo_2.src_scm_material_configuration_item_df
    WHERE ds = max_pt('argo_2.src_scm_material_configuration_item_df')
        and config_type = 'LABEL'
        AND config_value = 'BOM_LABEL'
        AND dr = 'N'
),
inventory as (
    select shop_id as pos_store_id,material_code,available_stock 
    --测试表
    --from argo_2_dev.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    --where ds = max_pt('argo_2_dev.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf')
    --线上表
    from argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    where ds = max_pt('argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf')
),
material_replace AS (
    SELECT  material_group_id,material_code,material_name
    --线上表
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    --测试表
    --FROM argo_2_dev.src_jxc_scm_material_group_relation_df_test
    --WHERE ds = MAX_PT('argo_2_dev.src_jxc_scm_material_group_relation_df_test') 
        AND dr = 'N'
),
is_bom_label as (
    select pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,bom_m.material_code,material_name,bom_sort,
        if(bom_label.material_code is null ,1,0) as is_bom_label --1:未标记 0:标记
    from bom_m
    left join bom_label
    on bom_m.material_code = bom_label.material_code
),
material_inventory as (
    select pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,material_code,material_name,bom_sort,is_bom_label,
        if(available_stock > 0,1,0) is_inventory --1:有库存 0:无库存
    from (
        select a.pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,a.material_code,a.material_name,bom_sort,is_bom_label,
            sum(available_stock) available_stock
        from is_bom_label a
        left join material_replace b
        on a.material_code = b.material_code
        left join material_replace c
        on b.material_group_id = c.material_group_id
        left join inventory d
        on a.pos_store_id = d.pos_store_id
        --and c.material_code = d.material_code
        and NVL(c.material_code,a.material_code) = d.material_code
        group by a.pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,a.material_code,a.material_name,bom_sort,is_bom_label
    )
),
confirm_relate as (
    select pos_store_id,store_code,store_old_code,dish_code,bom_relate_id
    from (
        select pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,bom_sort,
            row_number() over(partition by pos_store_id,dish_code order by greatest(is_bom_label,is_inventory) desc ,bom_sort desc) rn
        from (
            select pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,bom_sort,
                min(is_bom_label) is_bom_label --1:全未标记 0:存在标记
                ,min(is_inventory) is_inventory --1:全有库存 0:存在无库存
            from material_inventory
            group by pos_store_id,store_code,store_old_code,dish_code,bom_relate_id,bom_sort
        )
    )
    where rn = 1
)
insert overwrite table argo_2.dwd_bom_relate_view_df PARTITION (ds = '${todayhh}')
select pos_store_id,
        store_code,
        bom_relate_id,
        dish_code,
        store_old_code
        from confirm_relate
  --where pos_store_id IN ('E66F7658D00000008A0000000014B00C','C133524D90000000A60000000016E000')
        union 
        select pos_store_id,
            store_code,
            bom_relate_id,
            dish_code,
            store_old_code
        from d_bom
        where bom_type = 1
        --测试表
        --AND pos_store_id NOT IN (SELECT pos_store_id FROM argo_2_dev.bom_bmd_di where ds > 0) --白名单
        --线上表
        AND pos_store_id NOT IN (SELECT shop_id FROM argo_2.src_feishu_bom_store_df where ds = MAX_PT('argo_2.src_feishu_bom_store_df')) --白名单
        and rn = 1
  --AND pos_store_id IN ('E66F7658D00000008A0000000014B00C','C133524D90000000A60000000016E000')
;


insert overwrite table alg_prd.dwd_bom_relate_view_df PARTITION (ds = '${todayhh}')
SELECT pos_store_id,
            store_code,
            bom_relate_id,
            dish_code,
            store_old_code
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
;
