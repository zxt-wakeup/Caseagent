--@exclude_input=argo_2.dwd_jxc_dish_off_df
--@exclude_input=alg_prd.src_feishu_shop_dish_takedown_di
--@exclude_input=argo_2.dim_jxc_dish_base_df
--@exclude_input=argo_2.dim_jxc_store_material_base_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=alg_prd.src_scm_white_list_common_configuration_shop_df
--@exclude_input=argo_2.dim_jxc_bom_base_df
--@exclude_input=alg_prd.src_forecast_special_dish_type_df
--@exclude_input=alg_prd.dwd_dish_basck_classify_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=udi.src_chain_scm_wf_off_shelf_shop_df
--@exclude_input=udi.src_chain_scm_wf_off_shelf_df
--@exclude_input=argo_2.dwd_staging_jxc_yq_dish_off_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-13 19:20:44
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

----------下架
WITH 
dish_off AS (
    select 
        id,
        process_status_name ,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        off_shelf_date,
        submit_date , 
        applicant_name,
        applicant_job_name,
        applicant_dept_name,
        off_shelf_time,
        submit_time,
        off_reason,
        brand_name
    from argo_2.dwd_jxc_dish_off_df a
    where ds = '${bizdate}' --AND brand_name='焰请'
        and (   
            (brand_name='焰请' and REPLACE(SUBSTR(FROM_UNIXTIME(cast(submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}')
            OR 
            -- 创建时间大于前1天 8点
            FROM_UNIXTIME(cast(submit_time/1000 as bigint))> TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyy-MM-dd 08:00:00')
            OR
            (  --创建时间3天之内 状态为审核完成 并且 上一分区 创建时间3天之内 状态不为审核完成的数据
                REPLACE(SUBSTR(FROM_UNIXTIME(cast(submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
                AND a.process_status_name = '审核通过'
                AND exists(
                    SELECT 1
                    FROM argo_2.dwd_jxc_dish_off_df AS aa 
                    WHERE 
                        a.id = aa.id
                        AND aa.process_status_name <> '审核通过'
                        AND REPLACE(SUBSTR(FROM_UNIXTIME(cast(aa.submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
                        AND aa.ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
                )
            )
            OR
            (  --创建时间7天之内 将延迟处理的涵盖进来
                REPLACE(SUBSTR(FROM_UNIXTIME(cast(submit_time/1000 as bigint)),1,10),'-','') >= '${bizdate_3}'
                AND a.process_status_name = '审核通过'
                AND exists(
                    SELECT 1
                    FROM alg_prd.src_feishu_shop_dish_takedown_di AS aa 
                    WHERE aa.ds = '${bizdate}'
                        AND a.store_name = aa.on_5
                        AND FROM_UNIXTIME(cast(a.off_shelf_time/1000 as BIGINT )) = aa.on_2
                        AND a.dish_code = aa.on_7
                        AND aa.type = '0'
                        AND aa.on_23 = '延迟处理'
                )
            )
        )
        AND (NOT EXISTS(
                    SELECT 1
                        FROM alg_prd.dwd_dish_basck_classify_df AS b
                        WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                        AND category_id IN ('47','34','41','44','43','45','42')
                        -- AND a.store_code = b.store_code
                        AND a.dish_code = b.dish_code
                    )
                OR a.dish_code IN (SELECT split_part(txzt_text,',',2,2) AS dish_code 
                                        FROM (
                                            (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                                            FROM alg_prd.src_forecast_special_dish_type_df 
                                            WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
                                        )
                                )
            )
)
,bom as (
    SELECT pos_store_id,dish_code,material_code,material_name,re_name
    FROM  argo_2.dim_jxc_bom_base_df
    WHERE ds = MAX_PT('argo_2.dim_jxc_bom_base_df')
)
,dish_off_bom as (
    SELECT 
        a.id,
        process_status_name,
        a.pos_store_id,
        a.store_name,
        a.dish_code,
        a.dish_name,
        material_code,
        material_name,
        off_shelf_date,
        submit_date , 
        applicant_name,
        applicant_job_name,
        applicant_dept_name,
        re_name
    FROM dish_off a 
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
    SELECT  store_code
            ,store_old_code
            ,pos_store_id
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
    WHERE ds = MAX_PT('argo_2.dim_jxc_store_material_base_df')
)
,dish_dou as (
    SELECT 
        dish_off_bom.pos_store_id, 
        dish_off_bom.dish_code,  
        dish_off_bom.material_code
        ,WM_CONCAT(',',b.dish_code||':'||b.dish_name) AS dish_list
    FROM dish_off_bom
    INNER JOIN (
        SELECT bom.pos_store_id,bom.dish_code,MAX(dh.dish_name) AS dish_name,bom.material_code
        FROM bom
        LEFT JOIN (
            select dish_name,pos_store_id,dish_code
            from argo_2.dim_jxc_dish_base_df
            where ds = MAX_PT('argo_2.dim_jxc_dish_base_df') and is_sale=1
        )dh ON bom.pos_store_id=dh.pos_store_id and bom.dish_code=dh.dish_code
        WHERE NOT EXISTS(
                        SELECT 1
                        FROM dish_off_bom dob
                        WHERE bom.pos_store_id = dob.pos_store_id
                        AND bom.dish_code = dob.dish_code
                        AND bom.material_code = dob.material_code
                    )
        GROUP BY bom.pos_store_id,bom.dish_code,bom.material_code
    ) AS b
    ON dish_off_bom.pos_store_id = b.pos_store_id
        AND dish_off_bom.material_code = b.material_code
    GROUP BY dish_off_bom.pos_store_id, 
        dish_off_bom.dish_code,  
        dish_off_bom.material_code
)

INSERT OVERWRITE TABLE argo_2.dws_stagint_jxc_dish_off_detail_di PARTITION (ds = '${bizdate}')
SELECT 
    '菜品下架' AS proces_type,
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
    c.dish_list, --物料对应其他菜品 dish_list
    b.recent_open_day,
    a.re_name,
    b.is_blacklist,
    b.is_clutter
FROM 
    dish_off_bom a 
LEFT JOIN md ON a.pos_store_id=md.pos_store_id
LEFT JOIN dim_store_material b ON a.material_code=b.material_code AND  a.pos_store_id=b.pos_store_id
LEFT JOIN dish_dou c ON a.pos_store_id=c.pos_store_id AND a.dish_code=c.dish_code AND a.material_code=c.material_code
;


-- DROP TABLE dws_stagint_jxc_dish_off_detail_di;
-- CREATE TABLE IF NOT EXISTS dws_stagint_jxc_dish_off_detail_di(
-- 	proces_type STRING,
--     off_shelf_date DATETIME,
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
-- COMMENT '菜品下架告警dws层中间表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 