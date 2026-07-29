--odps sql 
--********************************************************************--
--创建时间:2024-08-06 14:53:50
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
WITH table1 AS 
    (SELECT  
    a.store_name
    ,a.material_code
    ,a.material_name
    ,b.route_categories
    ,a.ds
    ,order_data
    ,order_date_recommend
    ,order_date_real_order
    ,b.old_recommend
    ,order_date_recommend2
    ,order_date_recommend3
    ,inventory 门店期初
    ,inventory + (order_date_recommend - order_date_real_order) AS 修正后期初
    ,inventory + (old_recommend - order_date_real_order) AS 修正前期初
    ,inventory + (order_date_recommend2 - order_date_real_order) AS 修正2期初
    ,inventory + (order_date_recommend3 - order_date_real_order) AS 修正3期初
    ,reduce_sale_out
    ,ABS(order_date_recommend - order_date_real_order) AS 修正后偏差
    ,ABS(old_recommend - order_date_real_order) AS 修正前偏差
    ,ABS(order_date_recommend2 - order_date_real_order) AS 备用修正2偏差
    ,ABS(order_date_recommend3 - order_date_real_order) AS 备用修正3偏差
    ,IF(order_date_recommend = order_date_real_order,1,0) AS 修正后是否采纳
    ,IF(old_recommend = order_date_real_order,1,0) AS 修正前是否采纳
    ,IF(order_date_recommend2 = order_date_real_order,1,0) AS 修正2是否采纳
    ,IF(order_date_recommend3 = order_date_real_order,1,0) AS 修正3是否采纳
    ,IF(inventory > reduce_sale_out,1,0) AS 门店是否售罄
    ,IF(inventory + (order_date_recommend - order_date_real_order) > reduce_sale_out,1,0) AS 修正后是否售罄
    ,IF(inventory + (old_recommend - order_date_real_order) > reduce_sale_out,1,0) AS 修正前是否售罄
    ,IF(inventory + (order_date_recommend2 - order_date_real_order) > reduce_sale_out,1,0) AS 修正2是否售罄
    ,IF(inventory + (order_date_recommend3 - order_date_real_order) > reduce_sale_out,1,0) AS 修正3是否售罄
FROM    alg_prd.ads_seal_stock_all_index_di a
INNER JOIN   (
                SELECT  store_code
                        ,material_code
                        ,orderdate
                        ,shopname,material_name,recommendnum * unitmolecule / unitdenominator AS recommendnum
                        ,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories
                        ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec_old') * unitmolecule / unitdenominator AS old_recommend
                        ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec2') * unitmolecule / unitdenominator AS order_date_recommend2
                        ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec3') * unitmolecule / unitdenominator AS order_date_recommend3
                        ,calc_log
                        ,ds
                        ,version
                FROM    alg_prd.ads_material_recommend_num_di
                WHERE   ds >= '20240906' AND substr(version,9,2) = '13' 
                AND     GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.recommend_abnormal_flag') = '1'
            ) b
ON      a.store_code = b.store_code
AND     a.material_code = b.material_code
AND a.order_data = b.ds
WHERE   a.ds >= '20240904')

SELECT  
    route_categories
    ,SUM(IF(修正后偏差 = 0 ,1,0))
    ,SUM(IF(修正前偏差 = 0 ,1,0))
    ,SUM(修正后偏差) / SUM(order_date_real_order)
    ,SUM(修正前偏差) / SUM(order_date_real_order)
FROM    table1
GROUP BY 
    route_categories
;

SELECT store_name,material_code,material_name,COUNT(1) AS 标记天数 FROM
alg_prd.dwd_algo_material_recommend_abnormal_flag_di
WHERE ds > 0
AND shop_id IN (SELECT shop_id FROM udi.ods_chain_scm_white_shop_list_receive_df
    WHERE ds = MAX_PT ('udi.ods_chain_scm_white_shop_list_receive_df') AND area = '南昌区')
GROUP BY 
    store_name,material_code,material_name

;

SELECT  
    -- store_code
    --     ,material_code
    --     ,orderdate
    --     ,shopname
    --     ,material_name
    --     ,recommendnum * unitmolecule / unitdenominator AS recommendnum
    --     ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec_old') * unitmolecule / unitdenominator AS old_recommend
    --     ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec2') * unitmolecule / unitdenominator AS order_date_recommend2
    --     ,GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.new_recommend_num_spec3') * unitmolecule / unitdenominator AS order_date_recommend3
    --     ,calc_log
    --     ,ds
    --     ,version
    GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,COUNT(1)
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result'
AND     GET_JSON_OBJECT(calc_log,'$.hood.abnormal_fix_log.recommend_abnormal_flag') = '1'
GROUP BY 
    GET_JSON_OBJECT(calc_log,'$.route_categories') 