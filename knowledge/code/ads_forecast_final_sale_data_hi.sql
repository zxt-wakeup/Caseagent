--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
--odps sql 
--********************************************************************--
--创建时间:2023-07-17 15:25:22
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：每小时物料可开货状态有更新
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with priority AS (
SELECT 
    b.store_code,a.sap_code AS material_code,NVL(c.surplus_available_stock,-9999) AS surplus_available_stock,d.grounding_time
FROM
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') AND status = 1
    GROUP BY 
        customer_code,sap_code
    ) a 
INNER JOIN 
    (SELECT  
        store_code,pos_store_id,code
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) b
ON  a.customer_code = b.code
LEFT JOIN 
    (SELECT shop_id,material_code,surplus_available_stock FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df
    WHERE 
        ds = MAX_PT ('alg_prd.dws_stock_goods_inventory_snapshot_hh_df') 
    ) c 
ON  b.pos_store_id = c.shop_id AND a.sap_code = c.material_code
LEFT JOIN 
    (SELECT shop_id,material_code,grounding_time FROM alg_prd.src_sealstock_scm_material_grounding_history_hf WHERE ds = MAX_PT ('src_sealstock_scm_material_grounding_history_hf')) d 
ON  b.pos_store_id = d.shop_id AND a.sap_code = d.material_code
),
material_fc AS (
    SELECT * 
    FROM 
    alg_prd.ads_forecast_material_sale_data_di_v1 
    WHERE 
    ds=('${bizdate}')
)

INSERT OVERWRITE TABLE  alg_prd.ads_forecast_final_sale_data_hi PARTITION (ds='${bizdate}')
SELECT 
    a.store_code
    ,a.material_code
    ,a.material_name
    ,a.stock_unit
    ,a.biz_date
    ,a.forecast_qty
    ,a.forecast_version
    ,a.source
    ,a.calc_date
    ,a.etl_time
    ,a.flag
FROM (
    SELECT 
    k.* ,
    ROW_NUMBER() OVER (PARTITION BY k.store_code,k.material_code,k.biz_date ORDER BY IF(l.grounding_time IS NULL,0,1) DESC ,NVL(l.surplus_available_stock,0) DESC) rn 
    FROM material_fc k
    JOIN priority l
    ON k.store_code=l.store_code AND k.material_code=l.material_code
) a
WHERE a.rn = 1

