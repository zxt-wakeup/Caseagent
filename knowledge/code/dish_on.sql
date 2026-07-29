--odps sql 
--********************************************************************--
--创建时间:2026-01-22 13:25:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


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
            material_code,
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
    FROM argo_2.dws_jxc_dish_off_detail_di a
    WHERE a.ds = '20260124' 
        and  proces_type = '菜品下架'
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
                material_code,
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
        AND dish_updown_type = '菜品下架'
        ORDER BY dish_code,store_code
)

SELECT *
FROM new_data  a 
LEFT ANTI JOIN old_data b on a.store_name=b.store_name and a.dish_code=b.dish_code and a.material_code=b.material_code

-- SELECT *
-- FROM argo_2.dws_jxc_dish_off_detail_di
-- where ds = '20260124' and store_name='天津五店' and dish_code='14010103'

