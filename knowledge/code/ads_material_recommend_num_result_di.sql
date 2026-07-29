--@exclude_input=alg_prd.dwd_material_recommend_num_result_all_di
--@exclude_input=alg_prd.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2023-01-18 15:50:03
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ads_material_recommend_num_result_di PARTITION (ds = '${today}')
SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  calc_log,
  err_log,
  status,
  business_type
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result' 
 AND status IN (0,3)
UNION ALL 
SELECT 
    a.store_code,
    a.shopid,
    a.shopname,
    a.material_name,
    a.material_code,
    CAST(ROUND(a.recommendnum * a.unitmolecule / a.unitdenominator / b.unit_molecule * b.unit_denominator,0) AS STRING) AS recommendnum,
    b.unit_name AS recommendunit,
    b.unit_code AS recommendunitcode,
    a.turnunitcode,
    a.turnunitname,
    b.source_code,
    b.unit_denominator,
    b.unit_molecule,
    orderdate,
    currentdate,
    (SELECT version FROM alg_prd.ads_material_recommend_num_di WHERE ds = 'result' group by version) AS version,
    '',
    '',
    status,
    b.business_type
FROM 
    alg_prd.dwd_material_recommend_num_result_all_di a 
INNER JOIN 
    (SELECT 
        b.store_code,a.sap_code,source_code,business_type,unit_name,unit_code
        ,c.unit_denominator,c.unit_molecule
    FROM 
        (SELECT 
            customer_code,sap_code,source_code,business_type,unit_name,unit_code
            ,ROW_NUMBER() OVER(PARTITION BY customer_code,sap_code ORDER BY last_modify_time DESC ) rn 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
        ) a 
    INNER JOIN 
        (SELECT  
            pos_store_id,store_code ,sap_store_id,store_name, code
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
        (SELECT 
            material_code,material_unit_code,unit_denominator,unit_molecule
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) c 
    ON  a.sap_code = c.material_code AND a.unit_code = c.material_unit_code
    WHERE a.rn = 1
    ) b  
ON  a.store_code = b.store_code AND a.material_code = b.sap_code
WHERE 
    ds = MAX_PT ('alg_prd.dwd_material_recommend_num_result_all_di')
AND NOT EXISTS 
(SELECT  1
FROM    alg_prd.ads_material_recommend_num_di b
WHERE   b.ds = 'result'
AND     a.store_code = b.store_code
AND     a.material_code = b.material_code) 
;