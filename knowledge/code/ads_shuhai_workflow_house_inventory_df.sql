--@exclude_input=alg_prd.src_shuhai_t_product_storehouse_rel_df
--@exclude_input=alg_prd.src_shuhai_w_warehouse_outsourced_procurement_df
--@exclude_input=alg_prd.src_shuhai_w_warehouse_df
--odps sql 
--********************************************************************--
--创建时间:2024-04-10 15:28:38
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
    select 
     st.storehouse_code,
     st.storehouse_name,
     wsi.item_code AS spu_id,
     wim.item_name AS product_name,
     SUM(wsi.basic_qty) AS inventory,
     wsi.basic_unit_code,
     wiu.unit_name,
     wsi.company_code
    FROM  alg_prd.src_shuhai_w_stored_item_df  wsi
    left JOIN alg_prd.src_shuhai_t_product_storehouse_rel_df as rel 
           on rel.virtual_factory_code=wsi.company_code 
          and rel.tenant_code="shsc" 
          and rel.spu_id=wsi.item_code 
          and rel.unit_code=wsi.basic_unit_code
          AND rel.ds = '${bizdate}'
	LEFT JOIN alg_prd.src_shuhai_t_storehouse_df st 
           ON st.wms_code = wsi.warehouse_code 
          and  rel.storehouse_id=st.storehouse_code  
          AND st.deleted = '0'
          AND st.storehouse_type = 1 
          and st.wms_tenant_code = "shsc"
          AND st.ds = '${bizdate}'
    LEFT JOIN alg_prd.src_shuhai_w_location_df wl 
           ON wsi.warehouse_id = wl.warehouse_id 
          AND wsi.location_id = wl.id
          AND wl.ds = '${bizdate}'
    LEFT JOIN alg_prd.src_shuhai_w_item_master_df wim 
           ON wsi.warehouse_id = wim.warehouse_id  
          AND wsi.item_id = wim.id 
          AND wim.ds = '${bizdate}'
    LEFT JOIN alg_prd.src_shuhai_w_item_unit_df wiu 
           ON wsi.basic_unit_id = wiu.id  
          AND wsi.warehouse_id = wiu.warehouse_id
          AND wiu.ds = '${bizdate}'
    LEFT JOIN (SELECT warehouse_code,company_code,company_name 
                FROM src_shuhai_w_company_df
                WHERE ds = '${bizdate}'
                ) wout 
           ON wout.warehouse_code=wsi.warehouse_code 
          AND wout.company_code=wsi.company_code
    WHERE wl.location_type in ('GOOD_LOCATION','PICKING_LOCATION') 
      AND wsi.tenant_code = 'shsc' 
    --AND wsi.item_code = '4892217'
    AND wsi.ds = '${bizdate}'
    AND st.storehouse_code IS NOT NULL
    AND wout.warehouse_code is not null
    --AND rel.product_owner_code="SHGS"
GROUP BY st.storehouse_code,
     st.storehouse_name,
     wsi.item_code,
     wim.item_name,
     wsi.basic_unit_code,
     wiu.unit_name,
     wsi.company_code
)
INSERT OVERWRITE TABLE  alg_prd.ads_shuhai_workflow_house_inventory_df PARTITION (ds='${bizdate}')
SELECT r.city_id,
     r.city_name,
     wsi.storehouse_code,
     wsi.storehouse_name,
     wsi.spu_id,
     wsi.product_name,
     wsi.inventory,
     wsi.basic_unit_code,
     wsi.unit_name
FROM tb AS wsi
LEFT JOIN alg_prd.src_shuhai_t_product_storehouse_rel_df r 
       ON r.virtual_factory_code = wsi.company_code 
      AND r.spu_id = wsi.spu_id
      AND r.tenant_code = 'shsc'
      --AND r.product_owner_code="SHGS"
      AND wsi.basic_unit_code = r.unit_code
      AND r.ds = '${bizdate}'
      AND r.storehouse_id = wsi.storehouse_code 
;