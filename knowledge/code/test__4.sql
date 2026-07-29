--odps sql 
--********************************************************************--
--创建时间:2026-02-04 17:01:10
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2026-01-14 16:28:34
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

DROP TABLE argo_2.dws_jxc_dish_on_detail_di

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
        WHERE a.ds = 2026012108
        AND dish_updown_type = '菜品下架'
        ORDER BY dish_code,store_code

        union 

        SELECT proces_type ,
            off_shelf_date ,
            process_status_name ,
                store_code,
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
        FROM argo_2.dws_jxc_dish_on_detail_di a
        INNER JOIN (
            SELECT  pos_store_id,store_code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            AND     nation_code = 'CHN' and yc_brand_name='焰请烤肉铺子'
        )b ON a.pos_store_id = b.pos_store_id
        WHERE a.ds = '20260121'
        ORDER BY dish_code,store_code


DROP TABLE argo_2.dws_stagint_jxc_dish_on_detail_di

SELECT  DISTINCT b.store_name,b.shop_id,b.store_code
FROM (
    SELECT  *
    FROM    alg_prd.dwd_seal_stock_extract_check_df_transfer
    WHERE   SUBSTR(hs,1,8) >= '20240201'
    AND     check_status = '2'
    AND     type IN ('experiment02','experiment01','cutorder')
    AND     status IN ('0','3')
) a
LEFT JOIN (
    SELECT  *
    FROM    alg_prd.ads_algo_material_recommend_check_df
    WHERE   SUBSTR(ds,1,8) >= '20240201'
) b
ON      a.data_id = b.data_id
WHERE   b.store_name IS NOT NULL
AND     b.shop_id IN (
            SELECT  shop_id
            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
            WHERE   ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
            AND     config_id = 10062
            AND     dr = 'N'
        ) 


SELECT * from 
argo_2.dim_jxc_bom_base_df
WHERE ds = MAX_PT('argo_2.dim_jxc_bom_base_df') and store_name='焰请杭州二店' and dish_code='100001417'

SELECT * from 
argo_2.dws_stagint_jxc_dish_off_detail_di
WHERE ds = MAX_PT('argo_2.dws_stagint_jxc_dish_off_detail_di') and store_name='焰请杭州二店' and dish_code='100001417'
