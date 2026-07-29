--odps sql 
--********************************************************************--
--创建时间:2024-05-29 15:56:49
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH base AS 
    (SELECT 
        shopname,material_name,shopid,material_code,recommendnum 
        ,recommendunit,recommendunitcode,unitdenominator,unitmolecule
        ,GET_JSON_OBJECT(calc_log,'$.hood.order_base') AS order_base
        ,calc_log,orderdate
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE 
        ds >= '20240525'
    AND version IN ('20240525132803','20240526132739','20240527132736')
    AND GET_JSON_OBJECT(calc_log,'$.hood.hood_sign') = 'true'
    AND GET_JSON_OBJECT(calc_log,'$.hood.hood_flag') = 'min'
    AND GET_JSON_OBJECT(calc_log,'$.hood.order_base') > 0
    )
,index AS 
    (SELECT order_data,shop_id,material_code, order_date_recommend,order_date_real_order,order_date_recommend_byyy,inventory,reduce_sale_out
    FROM alg_prd.ads_seal_stock_all_index_di WHERE ds IN ('20240527','20240528','20240529')
    
    )
SELECT 
    a.shopname
    ,a.material_name
    ,a.shopid
    ,a.material_code
    ,a.orderdate
    ,a.recommendnum 
    ,a.recommendunit
    ,a.recommendunitcode
    ,b.order_date_recommend
    ,b.order_date_recommend_byyy
    ,b.order_date_real_order
    ,b.inventory 
    ,b.reduce_sale_out
FROM 
    base a 
LEFT JOIN 
    index b  
ON a.shopid = b.shop_id AND a.material_code = b.material_code AND a.orderdate = b.order_data
WHERE 
    ((order_base * unitdenominator) / unitmolecule) < 0.3
;




