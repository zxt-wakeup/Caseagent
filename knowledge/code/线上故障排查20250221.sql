--odps sql 
--********************************************************************--
--创建时间:2025-02-21 20:17:58
--创建者:杜娅丽-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH order_freq_base AS
    (SELECT  a.pos_store_id
            ,b.material_code
            ,a.config_date AS date_time
            ,1 AS priority
            ,1 AS open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,config_date
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df AS a
                WHERE   hs = '${todayhh}'
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,1 AS rel
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_name <> '杂货'
                    GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL
    --运营配置门店级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,2 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,date_time
                        ,open_flag
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,1 AS rel
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_name <> '杂货'
                    GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL 
    --运营配置门店分类级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,3 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,category_id
                        ,date_time
                        ,open_flag
                FROM    alg_prd.src_scm_order_goods_shop_category_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,parent_category_id
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    GROUP BY material_code,parent_category_id
                ) AS b
    ON      a.category_id = b.parent_category_id
    UNION ALL
    --运营配置门店物料级数据
    SELECT  
        shop_id AS pos_store_id
        ,material_code
        ,date_time
        ,4 AS priority
        ,open_flag
    FROM  alg_prd.src_scm_order_goods_shop_material_frequency_config_df AS a
    WHERE hs = '${todayhh}'
    AND STATUS = 1
    )

select count(1) from(
SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    order_freq_base
                WHERE material_code IS NOT NULL
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    ) a 





select count(1) from(
SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    uat.hzy_kaihuo_a_1_a 
                WHERE material_code IS NOT NULL
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    ) a 



    
--没问题
select count(1) from(
SELECT
    material_code
FROM alg_prd.src_jxc_scm_material_group_relation_df
WHERE ds = '20250218'
AND dr = 'N'
GROUP BY material_code
) a 


select count(1) from(
SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = '20250220'
    GROUP BY 
        customer_code,sap_code
) a 
where sap_code IS NOT NULL



select count(1) from(
SELECT 
    customer_code,sap_code 
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = '20250221'
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
GROUP BY 
    customer_code,sap_code
) a 
where sap_code IS NOT NULL



select count(1) from(
SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE ds = '20250219'
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE ds = '20250220'
    AND NVL(surplus_available_stock,0) > 0
) a 
