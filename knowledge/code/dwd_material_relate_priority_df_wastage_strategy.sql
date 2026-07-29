--odps sql 
--********************************************************************--
--create time:2025-10-13 13:39:16
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--门店表
WITH store1 as (
    select store_code,store_name,pos_store_id,sap_store_id,customer_code as code,city_name,1 as flag,sale_status
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    -- AND sale_status = 0
)
--分类表
,category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_category_rel_df')
    )
--物料集关系
,bom_relate AS 
    (SELECT material_group_id,material_code,material_name,1 as flag
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND dr = 'N'
    ) 
--近3月物料开货记录
,order AS 
    (SELECT 
        a.customer_code,b.sap_product_code
        ,MAX(a.create_time) AS last_order_time
    FROM 
        (SELECT  
            order_code,customer_code,create_time 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        and order_status <> 'cancel'
        AND REPLACE(SUBSTR(delivery_date,1,10),'-','') >= '${bizdate_90}'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code  
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        and item_status <> 'cancel'
        ) b 
    ON a.order_code = b.order_code
    GROUP BY 
        a.customer_code,b.sap_product_code
    )
--蜀海可开货
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))

        AND  EXISTS(
                        SELECT 1
                        FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = MAX_PT('alg_prd.dwd_algo_material_price_df') 
                        AND a.customer_code = b.customer_id
                        AND a.source_code = b.product_id
                    )     
    GROUP BY 
        customer_code,sap_code
    ) 
--上架时间
,grounding_history AS 
    (SELECT shop_id,material_code,MAX(grounding_time) AS grounding_time 
    FROM alg_prd.src_sealstock_scm_material_grounding_history_hf WHERE ds = MAX_PT ('alg_prd.src_sealstock_scm_material_grounding_history_hf')
    GROUP BY 
        shop_id,material_code
    )
--智能开货名单
,recommend_material_list AS 
    (SELECT t1.pos_store_id,t2.store_code,t1.material_code,1 AS recommend_flag
FROM( SELECT pos_store_id,material_code,1 AS recommend_flag
        FROM argo_2.dwd_jxc_store_material_base_df
        where ds=MAX_PT('argo_2.dwd_jxc_store_material_base_df')
        GROUP BY pos_store_id,material_code
    ) t1
JOIN
    (SELECT pos_store_id,store_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        where ds=MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
           ) t2
ON t1.pos_store_id = t2.pos_store_id
)
INSERT OVERWRITE TABLE argo_2.dwd_material_relate_priority_df_wastage_strategy PARTITION (ds = '${today}')
SELECT 
    UUID()
    ,c.pos_store_id
    ,c.store_code 
    ,c.sap_store_id
    ,c.store_name
    ,b.material_group_id
    ,b.material_code
    ,b.material_name
    ,d.last_order_time
    ,CAST (e.grounding_time AS DATETIME )
    ,ROW_NUMBER() OVER (PARTITION BY c.pos_store_id,b.material_group_id ORDER BY IF(cp1.sap_code IS NULL,0,1) DESC,NVL(f.recommend_flag,0) DESC, NVL(d.last_order_time,'1900-01-01 00:00:00') DESC,NVL(e.grounding_time,'1900-01-01 00:00:00') DESC,b.material_code DESC) rn 
    ,cp1.sap_code AS sap_code_new
    ,f.recommend_flag AS recommend_flag_new
FROM bom_relate b
INNER JOIN 
    category ca1 
ON  b.material_code = ca1.material_code --AND ca1.parent_category_name = '火锅底料'
INNER JOIN 
    store1 c  
ON  b.flag = c.flag
INNER JOIN --蜀海是可开货
    customer_product cp1
ON  c.code = cp1.customer_code
AND b.material_code = cp1.sap_code
LEFT JOIN 
    order d
ON  c.code = d.customer_code
AND b.material_code = d.sap_product_code
LEFT JOIN 
    grounding_history e 
ON  c.pos_store_id = e.shop_id
AND b.material_code = e.material_code
LEFT JOIN 
    recommend_material_list f 
ON  c.pos_store_id = f.pos_store_id
AND b.material_code = f.material_code
WHERE EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND b.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
 --AND b.material_code IN ('4063433','4062916')
;


INSERT OVERWRITE TABLE argo_2_dev.dwd_material_relate_priority_df_wastage_strategy PARTITION (ds = '${todayhh}')
SELECT
  id,
  pos_store_id,
  store_code,
  sap_store_id,
  store_name,
  material_group_id,
  material_code,
  material_name,
  last_order_time,
  grounding_time,
  rn,
  sap_code_new,
  recommend_flag_new
 FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
 WHERE ds = '${today}'
;

