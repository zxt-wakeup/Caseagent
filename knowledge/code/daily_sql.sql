--销量
CREATE TABLE argo_2_dev.dd_0625_2 AS 
WITH tb AS (
    SELECT material_code
          ,material_base_unit_code
          ,MAX(material_base_unit_name) AS material_base_unit_name
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    GROUP BY material_code
          ,material_base_unit_code
)
SELECT a.data_time as "日期"
      ,a.material_code as "物料编码"
      ,a.material_name as "物料名称"
      ,a.sales_num as "销数据"
      ,tb.material_base_unit_code as "单位编码"
      ,tb.material_base_unit_name as "单位名称"
FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df AS a
LEFT JOIN tb
  on a.material_code = tb.material_code
where a.ds >= 20260401
  AND a.shop_id in ('6A6E7A27CCF8A7BE000163E32A49206E')
  AND a.sales_num > 0
;


SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20260428
  AND store_name = '北京一百三十六店' 