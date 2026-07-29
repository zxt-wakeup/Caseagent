--odps sql 
--********************************************************************--
--创建时间:2024-09-02 10:48:49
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
        store_code,shopname,material_code,material_name,ds,shopid
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds = 'result' 
    AND status IN (0,3)
    AND (material_name LIKE '%净%' OR material_name LIKE '%去皮%')
    )
--门店实际数据
,table2 AS  
    (SELECT 
        store_code,material_code
        ,SUM(inventory) inventory
        ,SUM(reduce_sale_out) reduce_sale_out
        ,SUM(order_date_recommend) order_date_recommend
        ,SUM(order_date_real_order) order_date_real_order
        ,SUM(order_date_recommend_byyy) order_date_recommend_byyy
        ,SUM(IF(order_date_recommend>order_date_real_order,1,0)) AS reducenum
        ,COUNT(1) AS ordernum
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >= '20240817'
    GROUP BY 
        store_code,material_code
    -- AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    ) 
--净毛混用比例
,table3 AS 
    (SELECT  shop_id
            ,material_replace_code
            ,SUM(IF(b.material_name LIKE '%净%' OR b.material_name LIKE '%去皮%',NVL(a.change_amount*b.conversion_scale,0),0))/SUM(NVL(a.change_amount*b.conversion_scale,0))
            AS cole
    FROM    udi.ods_chain_scm_material_change_record_df a 
    INNER JOIN 
        (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N' ) b 
    ON  a.material_code = b.material_code
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
    AND     change_type = 'ADD_ORDER_GOODS' 
    AND     change_time BETWEEN '2024-08-26 08:00:00' AND '2024-09-01 08:00:00'
    GROUP BY shop_id,material_replace_code
    )
-- --净毛物料
-- ,table3 AS 
--     (SELECT
--         material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
--     FROM alg_prd.src_jxc_scm_material_group_relation_df
--     WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
--     AND dr = 'N' 
--     AND material_group_id IN 
--     (SELECT
--         material_group_id 
--     FROM alg_prd.src_jxc_scm_material_group_relation_df
--     WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
--     AND dr = 'N' AND (material_name LIKE '%净%' OR material_name LIKE '%去皮%'))
--     )
SELECT 
    a.shopname,a.material_code,a.material_name
    ,c.inventory,c.reduce_sale_out,c.order_date_recommend,c.order_date_recommend_byyy,c.order_date_real_order
    ,c.order_date_recommend - c.order_date_real_order AS flag
    ,reducenum/ordernum reduce_cole
    ,d.cole
FROM 
    table1 a 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code
LEFT JOIN 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N' ) b 
ON  a.material_code = b.material_code
LEFT JOIN
    table3 d  
ON  a.shopid = d.shop_id AND b.material_replace_code = d.material_replace_code
;

SELECT 
        store_code,shopname,material_code,material_name,ds,shopid
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240817' AND ds <= '20240830' AND SUBSTR(version,9,2) = 13  
    AND status IN (0,3)
    AND (material_name LIKE '%净%' OR material_name LIKE '%去皮%')

;

--看当前净菜订货效果

WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,ds,shopid
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240817' AND ds <= '20240830' AND SUBSTR(version,9,2) = 13 
    AND status IN (0,3)
    AND (material_name LIKE '%净%' OR material_name LIKE '%去皮%')
    )
--门店实际数据
,table2 AS  
    (SELECT 
        store_code,material_code,order_data
        ,inventory
        ,reduce_sale_out
        ,order_date_recommend
        ,order_date_real_order
        ,order_date_recommend_byyy
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >= '20240817' 
    AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    ) 
SELECT 
    a.shopname,a.material_code,a.material_name
    ,c.inventory,c.reduce_sale_out,c.order_date_recommend,c.order_date_recommend_byyy,c.order_date_real_order
    ,IF(c.inventory > c.reduce_sale_out,0,1) 门店是否售罄
    ,IF((c.inventory + (c.order_date_recommend - c.order_date_real_order)) > c.reduce_sale_out,0,1) 算法是否售罄
    ,IF(c.inventory + (c.order_date_recommend - c.order_date_real_order) < 0,0,c.inventory + (c.order_date_recommend - c.order_date_real_order)) 算法期初
FROM 
    table1 a 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data
;