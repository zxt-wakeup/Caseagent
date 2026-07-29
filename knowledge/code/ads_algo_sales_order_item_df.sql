--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=cmdm.dim_pub_store_basic_simple
--odps sql 
--********************************************************************--
--创建时间:2023-02-02 10:18:42
--创建者:刘杰 
--所属主题：
--功能说明：自动开货数据
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_algo_sales_order_item_df PARTITION (ds = '${bizdate}')
SELECT 
    UUID() AS data_id
    ,order.shop_code
    ,order.shop_id
    ,store.store_code
    ,store.store_name
    ,order.sales_order_id
    ,item.material_code
    ,item.material_name
	,item.gaia_product_code 
    ,item.recommend_num
    ,item.actual_num
    ,item.recommend_unit
    ,item.actual_unit
    ,item.recommend_unit_code
    ,item.actual_unit_code
    ,item.parent_category_id
    ,item.parent_category_name
    ,item.category_id
    ,item.category_name
	,item.creator
	,item.create_time 
	,item.modifier 
	,item.modify_time     ,'${bizdate}' AS adb_time
    ,GETDATE()    AS etl_time
FROM 
    (SELECT
        sales_order_id,shop_code,shop_id
    FROM alg_prd.src_sealstock_scm_sales_order_df
    WHERE ds = '${bizdate}'
    AND status = '1' AND dr = 'N'
    ) order
LEFT JOIN   
    (SELECT 
        scm_sales_order_id,a.material_code,a.material_name,gaia_product_code,recommend_num
        ,actual_num,recommend_unit,actual_unit,recommend_unit_code,actual_unit_code
        ,b.parent_category_id,b.parent_category_name,b.category_id,b.category_name,a.create_time
        ,a.creator,a.modifier,a.modify_time
    FROM alg_prd.src_sealstock_scm_sales_order_item_df a 
    left join udi.src_chain_scm_material_category_rel_df b
    on a.material_code=b.material_code
    and b.ds= max_pt('udi.src_chain_scm_material_category_rel_df')
    WHERE a.ds = '${bizdate}'
    AND a.dr = 'N'
    ) item 
ON  order.sales_order_id = item.scm_sales_order_id
LEFT JOIN 
    (SELECT 
        pos_store_id,store_code,store_name
    FROM 
        cmdm.dim_pub_store_basic_simple 
    WHERE 
        ds = max_pt('cmdm.dim_pub_store_basic_simple')    
    ) store
ON  order.shop_id = store.pos_store_id


;

  
