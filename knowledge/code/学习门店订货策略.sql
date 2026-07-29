--odps sql 
--********************************************************************--
--创建时间:2024-08-21 19:07:37
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT  
    shopname,a.material_code,a.material_name
    ,recommendnum,GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.recommend_learning_before')  AS old_recommend
    ,GET_JSON_OBJECT(calc_log,'$.hood.method_reason') 
    ,b.recommend 
    ,c.real_order *unitdenominator / unitmolecule AS real_order
    ,real_inventory,sell_num_hight
    ,calc_log
FROM    alg_prd_dev.ads_material_recommend_num_di a 
LEFT JOIN 
    (SELECT * FROM alg_prd.dwd_scm_sales_order_task_forecast_hf WHERE ds = '2024082117') b
ON  a.shopname = b.shop_name AND a.material_code = b.material_code
LEFT JOIN 
    (SELECT store_name,material_code,real_order  FROM alg_prd.ads_seal_stock_all_index_di WHERE ds = '20240821') c
ON  a.shopname = c.store_name AND a.material_code = c.material_code
LEFT JOIN 
    (SELECT store_name,material_code,real_inventory,sell_num_hight FROM alg_prd.ads_algo_material_recommend_check_df  WHERE ds = '2024082313') d
ON  a.shopname = d.store_name AND a.material_code = d.material_code
WHERE   a.ds = '20240821' AND a.version = '20240821174006'
AND GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.learning_flag') = 'true'
AND recommendnum < GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.recommend_learning_before')
;



SELECT  
    *
FROM    alg_prd.ads_material_recommend_num_di a 
WHERE   a.ds = 'result' 
AND GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.learning_flag') = 'true'
AND recommendnum < GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.recommend_learning_before')
;

SELECT 
    a.store_name,a.material_code,material_name,ds,order_date_recommend
    ,old_recommend 
    ,order_date_recommend_byyy,order_date_real_order
    ,inventory,reduce_sale_out
FROM 
    alg_prd.ads_seal_stock_all_index_di a
INNER JOIN 
    (SELECT store_code,material_code,orderdate
    ,GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.recommend_learning_before') *unitmolecule/unitdenominator AS old_recommend
    FROM alg_prd.ads_material_recommend_num_di WHERE ds >= '20240822' AND SUBSTR(version,9,2) = '13'
    AND GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.learning_flag') = 'true'
    AND recommendnum < GET_JSON_OBJECT(calc_log,'$.hood.learning_humanity_log.recommend_learning_before')
    ) b
ON  a.store_code = b.store_code AND a.material_code = b.material_code AND a.order_data = b.orderdate
WHERE a.ds >= '20240824'
;

SELECT 
   *
FROM 
    alg_prd.ads_seal_stock_all_index_di a
WHERE ds = '20240828'
AND store_name = '诸暨一店' AND material_code = '4040384';

SELECT COUNT(1) FROM 
(SELECT 
   COUNT(1)
FROM 
    alg_prd.ads_seal_stock_all_index_di a
WHERE ds = '20240825'
GROUP BY 
    store_code,material_code
HAVING COUNT(1) > 1)
