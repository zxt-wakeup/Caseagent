--odps sql 
--********************************************************************--
--创建时间:2024-09-06 15:30:19
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type'),COUNT(1),version
FROM    alg_prd_dev.ads_material_recommend_num_di
WHERE   ds = 'result' --AND version = '20240902143134'
AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('短保品','冷藏')
GROUP BY
    GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type'),version
;

SELECT 
    -- a.store_code,a.shopname,a.material_code,a.material_name,a.route_categories,hood_order_type
    -- ,a.new_recommend_num,b.recommendnum,b.recommend_byyy,b.real_order
    -- ,b.inventory
    -- ,b.reduce_sale_out
    -- ,IF(b.recommendnum = b.real_order,1,0) AS 优化前门店是否采纳
    -- ,IF(a.new_recommend_num = b.real_order,1,0) AS 优化后门店是否采纳
    -- ,IF(b.recommendnum = b.recommend_byyy,1,0) AS 优化前运营是否采纳
    -- ,IF(a.new_recommend_num = b.recommend_byyy,1,0) AS 优化后运营是否采纳
    route_categories
    ,COUNT(1) AS num 
    ,SUM(IF(b.recommendnum = b.real_order,1,0)) 优化前门店是否采纳
    ,SUM(IF(a.new_recommend_num = b.real_order,1,0)) 优化后门店是否采纳
    ,SUM(IF(b.recommendnum = b.recommend_byyy,1,0)) 优化前运营是否采纳
    ,SUM(IF(a.new_recommend_num = b.recommend_byyy,1,0)) 优化后运营是否采纳
    -- ,IF(b.inventory+(a.recommend_num - b.order_date_real_order) > b.reduce_sale_out,0,1) 兜底后是否售罄
    -- ,IF(b.inventory+(a.old_recommend_num - b.order_date_real_order) > b.reduce_sale_out,0,1) 兜底前是否售罄
    -- ,b.inventory / b.reduce_sale_out 门店周转
    -- ,(b.inventory+(a.recommend_num - b.order_date_real_order)) / b.reduce_sale_out 兜底后周转
    -- ,(b.inventory+(a.old_recommend_num - b.order_date_real_order)) / b.reduce_sale_out 兜底前周转
FROM 
    (SELECT  store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories
         ,GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type') AS hood_order_type
        ,ds
        ,recommendnum * unitmolecule / unitdenominator AS new_recommend_num
    FROM    alg_prd_dev.ads_material_recommend_num_di
    WHERE   
    -- ds = '20240902' AND version = '20240902143134'
    -- ds = '20240903' AND version = '20240903152655'
    ds = 'result'
    AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('短保品','冷藏')
    AND status IN (0,3)
    ) a 
LEFT JOIN
    (SELECT 
        store_code,material_code,ds,order_data,real_order,recommendnum,recommend_byyy
        ,inventory
        ,reduce_sale_out
        -- ,order_date_recommend
        -- ,order_date_recommend_byyy
        -- ,order_date_real_order
    FROM alg_prd.ads_seal_stock_all_index_di a 
    WHERE ds = '20240909'
    ) b  
ON  a.material_code = b.material_code
AND a.store_code = b.store_code 
GROUP BY 
     route_categories
-- WHERE 
--     b.inventory >0 or (b.inventory+(b.order_date_recommend - b.order_date_real_order)) > 0
--     or (b.inventory+(a.new_recommend_num - b.order_date_real_order)) > 0
;


SELECT *
FROM    alg_prd_dev.ads_material_recommend_num_di
WHERE   ds = 'result' 
AND store_code = '109429' AND material_code = '4003966';

SELECT * FROM alg_prd.dwd_algo_material_order_num_di WHERE ds = '20240905'

;

SELECT  store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.hood.inventory_y') AS inventory_y
         ,GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type') AS hood_order_type
        ,ds
        ,recommendnum * unitmolecule / unitdenominator AS new_recommend_num
    FROM    alg_prd_dev.ads_material_recommend_num_di
    WHERE   
    ds = 'result'
    AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('短保品','冷藏')
    AND status IN (0,3) 