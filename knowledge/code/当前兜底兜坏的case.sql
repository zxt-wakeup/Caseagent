--odps sql 
--********************************************************************--
--创建时间:2024-09-05 19:43:13
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 
CREATE TABLE uat.liuj_20240905_01 LIFECYCLE 10 AS  
SELECT 
    a.store_code,a.shopname,a.material_code,a.material_name,a.route_categories
    ,a.recommend_num,a.old_recommend_num,b.order_date_real_order
    ,b.inventory
    ,b.reduce_sale_out
    ,IF(a.recommend_num = b.order_date_real_order,1,0) AS 兜底后是否采纳
    ,IF(a.old_recommend_num = b.order_date_real_order,1,0) AS 兜底前是否采纳
    ,IF(b.inventory > b.reduce_sale_out,0,1) 门店是否售罄
    ,IF(b.inventory+(a.recommend_num - b.order_date_real_order) > b.reduce_sale_out,0,1) 兜底后是否售罄
    ,IF(b.inventory+(a.old_recommend_num - b.order_date_real_order) > b.reduce_sale_out,0,1) 兜底前是否售罄
    ,b.inventory / b.reduce_sale_out 门店周转
    ,(b.inventory+(a.recommend_num - b.order_date_real_order)) / b.reduce_sale_out 兜底后周转
    ,(b.inventory+(a.old_recommend_num - b.order_date_real_order)) / b.reduce_sale_out 兜底前周转
FROM 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
        ,GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num')* unitmolecule / unitdenominator AS recommend_num
        ,GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')* unitmolecule / unitdenominator AS old_recommend_num
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240824' AND ds <= '20240830' AND SUBSTR(version,9,2) = 13 
    AND status IN (0,3)
    AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') IN ('True','true')
    AND GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') <> GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num') 
    ) a 
LEFT JOIN
    (SELECT 
        store_code,material_code,ds,order_data
        ,inventory
        ,reduce_sale_out
        ,order_date_recommend
        ,order_date_real_order
    FROM alg_prd.ads_seal_stock_all_index_di a 
    WHERE ds >= '20240824'
    ) b  
ON  a.material_code = b.material_code
AND a.store_code = b.store_code AND a.ds = b.order_data
WHERE 
    b.inventory >0 or (b.inventory+(a.recommend_num - b.order_date_real_order)) > 0
    or (b.inventory+(a.old_recommend_num - b.order_date_real_order)) > 0
;

SELECT 
    route_categories,COUNT(1),SUM(兜底后是否采纳),SUM(兜底前是否采纳)
FROM 
    uat.liuj_20240905_01
WHERE 
    兜底后是否售罄 = 0 AND 兜底前是否售罄 = 0
AND 兜底后周转 < 兜底前周转
GROUP BY 
    route_categories
 ORDER BY 
route_categories