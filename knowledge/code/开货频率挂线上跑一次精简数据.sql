--odps sql 
--********************************************************************--
--创建时间:20240513
--创建者:刘杰
--所属主题：(进销存)
--功能说明：（新版开货频率）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
--门店配置影响日期
create table uat.order_freq_base_linshi_a_ex as 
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
                WHERE   hs = '${todayhh}' and TO_DATE(config_date,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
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
                WHERE   hs = '${todayhh}' and TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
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
                WHERE   hs = '${todayhh}' and TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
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
    WHERE hs = '${todayhh}' and TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    AND STATUS = 1
    )
select * from order_freq_base;

SET odps.sql.type.system.odps2 = true;
CREATE table uat.order_freq_linshi_b_ex as
with order_freq AS 
    (SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    uat.order_freq_base_linshi_a_ex
                WHERE material_code IS NOT NULL
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    )
SELECT * from order_freq;
--蜀海门店编码
SET odps.sql.type.system.odps2 = true;
CREATE table uat.order_freq_linshi_c_ex as 
with store_attribute AS 
    (SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
--蜀海可开货物料
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
--此门店物料蜀海存在
,customer_product2 AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
    GROUP BY 
        customer_code,sap_code
    )
--库存或在途不为0
,kc AS 
    (SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_opengoods_ontheway_hh_df')
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_df')
    AND NVL(surplus_available_stock,0) > 0)
SELECT 
    UUID() AS data_id
    ,a.pos_store_id
    ,a.material_code
    ,a.order_date_source
    ,a.order_date 
    ,GETDATE()
FROM 
    uat.order_freq_linshi_b_ex a
INNER JOIN 
    store_attribute b
ON a.pos_store_id = b.pos_store_id
LEFT JOIN 
    customer_product AS cu --限制为只取可开货物料
ON  cu.customer_code = b.code
AND cu.sap_code = a.material_code
LEFT JOIN 
    customer_product2 AS cu2 --限制为可替换物料中在蜀海可开货物料存在
ON  cu2.customer_code = b.code
AND cu2.sap_code = a.material_code
WHERE 
    ( --1.运营配置可替换物料
        (material_code IN 
                        (SELECT
                            material_code
                        FROM alg_prd.src_jxc_scm_material_group_relation_df
                        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
                        AND dr = 'N'
                        GROUP BY material_code
                        )
        AND cu2.sap_code IS NOT NULL
        )
    OR --2.开货状态为可开货的物料
        (cu.sap_code IS NOT NULL
        )
    OR --3.库存或在途库存不为0的物料
        (EXISTS(SELECT 1
                 FROM kc
                WHERE a.pos_store_id = kc.pos_store_id
                  AND a.material_code = kc.material_code
                )
        )
    )
;

