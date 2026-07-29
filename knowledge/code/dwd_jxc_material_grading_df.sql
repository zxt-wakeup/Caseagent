
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--odps sql 
--********************************************************************--
--create time:2025-10-15 18:09:57
--********************************************************************--
create table if not EXISTS argo_2.dwd_jxc_material_grading_df(
    material_code STRING COMMENT '物料名称code',
	material_name STRING COMMENT '物料名称',
	category_id STRING COMMENT '二级编码',
	category_name STRING COMMENT '二级名称',
	parent_category_id STRING COMMENT '一级编码',
	parent_category_name STRING COMMENT '一级名称',
	storage_mode_label STRING COMMENT '温层',
	sku_code STRING COMMENT 'sku编码',
	unit_code STRING COMMENT '单位编码',
	area STRING COMMENT '大仓',
	store_name STRING COMMENT '门店',
	unit_name STRING COMMENT '单位名称',
	task_config_status STRING COMMENT '是否可加入智能物料 0：否，1：是'
)
comment '物料分类明细表'
PARTITIONED BY
(
  ds string comment '日期'
);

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
    FROM (
        SELECT 
            customer_code,sap_code,unit_name,unit_code,source_code
        FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    ) a 
    INNER JOIN (
        SELECT  
            pos_store_id,store_code ,sap_store_id,area,store_name,customer_code as code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b  
    ON a.customer_code = b.code 
    GROUP BY a.sap_code 
        ,a.unit_code 
        ,a.source_code
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_material_grading_df PARTITION (ds = '${bizdate}')
SELECT a.material_code AS "物料编码"
      ,sm.sku_name AS "物料名称"
      ,a.category_id AS "二级编码"
      ,a.category_name AS "二级名称"
      ,a.parent_category_id AS "一级编码"
      ,a.parent_category_name AS "一级名称"
      ,sm.storage_mode_label AS "温层信息"
      ,tb.source_code AS sku_code --sku编码
      ,tb.unit_code --开货单位编码
      ,tb.area
      ,tb.store_name
      ,tb.unit_name
      ,sm.task_config_status
 FROM (
    select *
    FROM udi.ods_chain_scm_material_category_rel_df
    where ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
) AS a
LEFT JOIN (
    SELECT sap_code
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
;