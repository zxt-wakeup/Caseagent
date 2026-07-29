--odps sql 
--********************************************************************--
--创建时间:2024-08-14 16:37:32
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
    a.shopname,a.material_code,a.material_name
    ,a.recommendnum,a.hood_recommend,a.old_recommend_num
    ,b.inventory,b.reduce_sale_out,b.order_date_real_order,b.order_date_recommend_byyy,b.order_date_recommend
FROM 
    (SELECT  
        shopname,material_code,material_name,recommendnum,recommendunit
        ,GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') AS hood_recommend
        ,GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num') AS old_recommend_num
        ,GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') AS hood_sign
    FROM    alg_prd.ads_material_recommend_num_di
    WHERE   ds = '20240811' AND version = '20240811133136'
    AND GET_JSON_OBJECT(calc_log,'$.ortools_info.or_model_sign') = 'True'
    AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') = 'True'
    AND GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num') <> GET_JSON_OBJECT(calc_log,'$.hood.old_recommend_num')
    ) a 
LEFT JOIN 
    (SELECT 
        store_name,material_code,inventory,reduce_sale_out,order_date_real_order,order_date_recommend,order_date_recommend_byyy
    FROM 
        alg_prd.ads_seal_stock_all_index_di 
    WHERE 
        ds = '20240813'
    ) b  
ON  a.shopname = b.store_name AND a.material_code = b.material_code

