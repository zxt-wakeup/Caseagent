--@exclude_input=argo_2.src_forecast_special_dish_type_df
--@exclude_input=argo_2.dwd_dish_basck_classify_df
--@exclude_input=alg_prd.src_feishu_shop_dish_takedown_di
--@exclude_input=argo_2.dim_jxc_bom_base_df
--@exclude_input=alg_prd.src_scm_white_list_common_configuration_shop_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.dim_jxc_store_material_base_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-15 19:45:16
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH dish_on as (
    SELECT 
        dish_on_type,
        off_shelf_date,
        process_status_name,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        submit_date,
        brand_name
    FROM argo_2.dwd_jxc_dish_on_df a 
    WHERE ds = '${bizdate}' --and brand_name='焰请'
        and (
            submit_date > TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyy-MM-dd 08:00:00')
            OR 
            (
                dish_on_type='门店上架'
                and
                submit_date > TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyy-MM-dd 08:00:00')
                and exists(
                    SELECT 1
                    FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                    WHERE aa.ds = '${bizdate}'
                        AND a.store_name = aa.on_5
                        AND a.off_shelf_date = aa.on_2
                        AND a.dish_code = aa.on_7
                        AND aa.type = '1'
                        AND aa.on_23 = '延迟处理'
                    )
            )
            OR 
            (
                dish_on_type in ('赠品上架','新品上架','新品推广')
                and
                submit_date > TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyy-MM-dd 08:00:00')
                and exists(
                    SELECT 1
                    FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                    WHERE aa.ds = '${bizdate}'
                        AND a.store_name = aa.on_5
                        AND a.dish_code = aa.on_7
                        AND aa.type = '1'
                        AND aa.on_23 = '延迟处理'
                    )
            )
        )
        AND 
        (
            NOT EXISTS
            (
                SELECT 1
                FROM argo_2.dwd_dish_basck_classify_df AS b
                WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
                AND category_id IN ('47','34','41','44','43','45','42')
                -- AND a.store_code = b.store_code
                AND a.dish_code = b.dish_code
            )
            OR 
            a.dish_code IN 
                ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
                    FROM (
                        (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                        FROM argo_2.src_forecast_special_dish_type_df 
                        WHERE ds = MAX_PT('argo_2.src_forecast_special_dish_type_df') )
                )
            )
        )
)
,bom as (
    SELECT pos_store_id,dish_code,material_code,material_name,re_name
    FROM  argo_2.dim_jxc_bom_base_df
    WHERE ds = MAX_PT('argo_2.dim_jxc_bom_base_df')
)
,dish_on_bom as (
    SELECT 
        a.dish_on_type,
        a.process_status_name,
        a.pos_store_id,
        a.store_name,
        a.dish_code,
        a.dish_name,
        material_code,
        material_name,
        off_shelf_date,
        submit_date submit_date, 
        re_name
    FROM dish_on a 
    LEFT JOIN 
        bom b on a.dish_code = b.dish_code and a.pos_store_id = b.pos_store_id
    INNER JOIN 
        (
            SELECT  shop_id
            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
            WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
            AND     config_id = 10062
            AND     dr = 'N'
        ) c on a.pos_store_id=c.shop_id  
)
,md AS 
(
    SELECT  
            pos_store_id
            ,store_name
            ,NVL(city_code,1) AS city_id
            ,1 AS cou
            ,customer_code
            ,area
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    AND     nation_code = 'CHN'
)
,dim_store_material as (
    SELECT 
        *
    FROM argo_2.dim_jxc_store_material_base_df
    WHERE ds = '${bizdate}'
)


INSERT OVERWRITE TABLE argo_2.dws_stagint_jxc_dish_on_detail_di PARTITION (ds = '${bizdate}')
SELECT 
    dish_on_type AS proces_type,
    a.off_shelf_date,
    a.process_status_name,
    a.pos_store_id,
    md.store_name,
    md.area,
    a.dish_code,
    a.dish_name,
    '-' AS dish_category,
    a.material_code,
    a.material_name,
    b.parent_category_name,
    b.category_name,
    b.if_open,
    b.if_replace_open,
    b.bom_list,
    b.is_open_material,
    b.direct_delivery_open_status,
    b.task_config_status,
    '' dish_list, --物料对应其他菜品 dish_list
    b.recent_open_day,
    a.re_name,
    b.is_blacklist,
    b.is_clutter
FROM 
    dish_on_bom a 
LEFT JOIN md ON a.pos_store_id=md.pos_store_id
LEFT JOIN dim_store_material b ON a.material_code=b.material_code AND  a.pos_store_id=b.pos_store_id
;


-- DROP TABLE dws_stagint_jxc_dish_on_detail_di;
-- CREATE TABLE IF NOT EXISTS dws_stagint_jxc_dish_on_detail_di(
-- 	proces_type STRING,
--     off_shelf_date STRING,
--     process_status_name STRING,
--     pos_store_id STRING,
--     store_name STRING,
--     area STRING,
--     dish_code STRING,
--     dish_name STRING,
--     dish_category STRING,
--     material_code STRING,
--     material_name STRING,
--     parent_category_name STRING,
--     category_name STRING,
--     if_open STRING,
--     if_replace_open STRING,
--     bom_list STRING,
--     is_open_material STRING,
--     direct_delivery_open_status STRING,
--     task_config_status STRING,
--     dish_list STRING,
--     recent_open_day STRING,
--     re_name STRING,
--     is_blacklist STRING,
--     is_clutter STRING
-- ) 
-- COMMENT '菜品上架告警dws层中间表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 