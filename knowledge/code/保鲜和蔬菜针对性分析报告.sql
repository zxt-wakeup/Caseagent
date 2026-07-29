--odps sql 
--********************************************************************--
--创建时间:2024-08-22 10:33:55
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240728' AND ds <= '20240817' AND SUBSTR(version,9,2) = 13 
    AND status IN (0,3)
    )
--门店实际数据，替换物料集维度
,table2 AS  
    (SELECT 
        store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >= '20240728'
    AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    ) 
INSERT OVERWRITE TABLE alg_prd_dev.liujie_003 
SELECT 
    a.shopname,a.material_code,a.material_name,a.route_categories,c.ds AS busi_date
    ,b.parent_category_name,c.inventory,c.reduce_sale_out,c.order_date_recommend,c.order_date_recommend_byyy,c.order_date_real_order
FROM 
    table1 a 
INNER JOIN 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ) b  
ON  a.material_code = b.material_code 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data
WHERE parent_category_name IN ('保鲜','果蔬')
;

SELECT 
    parent_category_name,shopname,material_code,material_name
    ,to_json(map_agg(order_date_real_order,order_real_num)) AS order_real
    ,MAX(order_real_num) / SUM(order_real_num)
FROM 
    (SELECT 
        parent_category_name,shopname,material_code,material_name,order_date_real_order,COUNT(1) AS order_real_num
    FROM 
        alg_prd_dev.liujie_003 
    GROUP BY 
        parent_category_name,shopname,material_code,material_name,order_date_real_order
    )
GROUP BY 
    parent_category_name,shopname,material_code,material_name
HAVING
    SUM(order_date_real_order) > 0 AND SUM(order_real_num) > 5
;
