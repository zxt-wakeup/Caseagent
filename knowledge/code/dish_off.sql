
WITH new_data as (
    SELECT proces_type ,
            off_shelf_date ,
            process_status_name ,
                pos_store_id,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_category dish_type,
                nvl(material_code,'-') material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM argo_2.dws_jxc_dish_on_detail_di a
        WHERE a.ds = '20260124'
            and  proces_type <> '菜品下架'
        ORDER BY dish_code,pos_store_id
)
,old_data as (
        SELECT dish_updown_type,
                updown_time,
                process_type,
                store_code,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_type,
                nvl( material_code,'-') material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM alg_prd.ads_open_dish_off_di a
        WHERE a.ds = '2026012508'
        AND dish_updown_type <> '菜品下架' 
        ORDER BY dish_code,store_code
)


SELECT *
FROM new_data a 
LEFT ANTI JOIN old_data b on a.store_name=b.store_name and a.dish_code=b.dish_code and a.material_code=b.material_code
