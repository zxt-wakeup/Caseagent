--odps sql 
--********************************************************************--
--创建时间:2023-05-25 14:30:23
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--海豹后台最新的物料分类明细，保留物料编码、物料名称和一二级分类
--物料编码、物料名称和一二级分类
set odps.sql.hive.compatible=true ;
WITH tb AS (
    SELECT a.sap_code
          ,a.source_code
          ,a.unit_code
          ,MAX(a.unit_name) AS unit_name
          ,WM_CONCAT(distinct ',',b.area) AS area
          ,WM_CONCAT(distinct ',',b.store_name) AS store_name
    FROM (SELECT 
                customer_code,sap_code,unit_name,unit_code,source_code
            FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
            WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
            AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
            ) a 
        INNER JOIN 
            (SELECT  
                pos_store_id,store_code ,sap_store_id,area,store_name,code
            FROM    
                cmdm.dim_pub_store_basic a
            LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS re
              ON a.store_name = re.shop_name
             AND re.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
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
                a.ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) b  
        ON  a.customer_code = b.code 
        GROUP BY a.sap_code 
          ,a.unit_code 
          ,a.source_code
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_material_grading_df PARTITION (ds = '${bizdate}')
SELECT a.material_code AS "物料编码"
      ,sm.sku_name AS "物料名称"
      ,a.category_id AS "二级编码"
      ,a.category_name AS "二级名称"
      ,a.parent_category_id AS "一级编码"
      ,a.parent_category_name AS "一级名称"
      ,GETDATE()
      ,sm.storage_mode_label AS "温层信息"
      ,tb.source_code AS sku_code --sku编码
      ,tb.unit_code --开货单位编码
      ,tb.area
      ,tb.store_name
      ,tb.unit_name
      ,sm.task_config_status
 FROM udi.ods_chain_scm_material_category_rel_df AS a
 LEFT JOIN (SELECT sap_code
                  ,MAX(sku_name) AS sku_name
                  ,MAX(storage_mode_label) AS storage_mode_label
                  ,MAX(task_config_status) AS task_config_status
              FROM udi.ods_chain_scm_material_df
             WHERE ds = '${bizdate}'
             GROUP BY sap_code
              ) sm
   on sm.sap_code = a.material_code
LEFT JOIN tb
    ON a.material_code = tb.sap_code
WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
;

--select sm.sku_name,
--       sm.sap_code,
--       sm.create_time,
--       smcr.last_modifier,
--       smcr.last_modify_time,
--       sm.category_third_id hiCategoryThirdId,
--       smcr.category_id ownCategorySecondId,
--       smcr.category_name ownCategorySecondName,
--       smcr.parent_category_id ownCategoryFirstId,
--       smcr.parent_category_name ownCategoryFirstName,
--       sm.storage_mode_label
--        from udi.ods_chain_scm_material_df sm
--        right join scm_material_category_rel smcr on sm.sap_code = smcr.material_code
