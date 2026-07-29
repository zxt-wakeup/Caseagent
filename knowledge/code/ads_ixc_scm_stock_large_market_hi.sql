--odps sql 
--********************************************************************--
--创建时间:2023-07-14 14:41:48
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：大盘任务门店物料表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT
	sku.sap_code AS material_code,
	sku.sku_name AS material_name,
	uc.material_base_unit_code as material_unit_code,
	su.unit_name as unit_name,
	sku.sku_name_py_full as mapping_goods_py_full,
	sku.sku_name_py_short as mapping_goods_py_short
FROM
	udi.gyl_t_product_sku_3 sku
	LEFT JOIN uds.ads_supply_scm_material_unit_conversion_view_df uc 
           ON uc.material_code = sku.sap_code
          AND uc.ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
	LEFT JOIN uds.ads_supply_scm_unit_view_df su 
           ON su.unit_code = uc.material_base_unit_code 
          AND su.ds = MAX_PT('uds.ads_supply_scm_unit_view_df')
WHERE sku.ds = MAX_PT('udi.gyl_t_product_sku_3')
  --AND sku.sap_code = '4035997'
  )
INSERT OVERWRITE TABLE alg_prd.ads_ixc_scm_stock_large_market_hi PARTITION (ds = '${bizdate}')
SELECT t.material_code
      ,mt.material_name
      ,st.shop_id
      ,t.sap_store_code AS sap_shop_code
      ,st.store_name AS shop_name ----'门店名称',
      ,st.pro_id AS province_code --省份code',
      ,st.province_name --省份名称',
      ,st.area_city_id AS city_code --城市code',
      ,st.city_name --城市名称',
      ,m.category_id AS own_category_id --自定义二级分类id',
      ,m.category_name AS own_category_name --自定义二级分类名称',
      ,m.parent_category_id AS own_category_parent_id --自定义一级分类id',
      ,m.parent_category_name AS own_category_parent_name --自定义一级分类名称',
      ,GETDATE()
FROM (
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi.src_sap_inventory_mard_hi 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND WERKS = LGORT --"WERKS=LGORT，是有效数据 展示的时候需要过滤，同步SAP的时候也需要过滤（目前DataX同步已经处理）"
        AND LVORM = ''      --"LVORM=‘’，表示非冻结物料，是有效数据 展示的时候需要过滤，同步SAP的时候也需要过滤（可以考虑用这个字段定时清海豹库存表）"
        AND LABST != 0       --"LABST=0，可以盘0或者直接不盘 前端要考虑支持筛选或者过滤，这部分物料正常店里就不应该有，并且盘了也没用
)t
LEFT JOIN (SELECT material_code
                 ,material_name
                 ,parent_category_id
                 ,parent_category_name
                 ,category_id
                 ,category_name
           FROM alg_prd.ads_jxc_material_grading_df
           WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
            ) AS m
       ON t.material_code = m.material_code
LEFT JOIN (SELECT sap_shop_code AS sap_store_id
                 ,shop_id
                 ,store_name
                 ,prov_id || '0000' AS pro_id
                 ,prov_name AS province_name
                 ,city_id || '00' AS area_city_id
                 ,city_name
            FROM alg_prd.src_ipms_td_shop_di
            WHERE ds = MAX_PT('alg_prd.src_ipms_td_shop_di')
            ) AS st
      ON t.sap_store_code = st.sap_store_id
LEFT JOIN (SELECT material_code,MAX(material_name) AS material_name
           FROM uds.ads_supply_scm_material_unit_conversion_view_df
          WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
           GROUP BY material_code
           ) AS mt
      ON t.material_code = mt.material_code
WHERE st.shop_id IS NOT NULL
  --AND st.store_type = '大陆'
  AND t.material_code IN (SELECT material_code FROM tb)
;
