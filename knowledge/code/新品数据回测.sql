--odps sql 
--********************************************************************--
--创建时间:2024-06-17 17:59:13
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
    a.shopid,a.shopname,a.material_code,a.material_name,a.orderdate
    ,b.recommendnum,b.order_date_recommend_byyy,b.real_order
FROM 
    (SELECT 
    shopid,shopname,material_code,material_name,orderdate
    FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds >= '20240603' AND ds <= '20240614' 
    AND SUBSTR(version,9,2) = '13'
    AND GET_JSON_OBJECT(calc_log,'$.order_type') = '新品订货'
    ) a 
LEFT JOIN 
    (SELECT 
        *
    FROM 
        alg_prd.ads_seal_stock_all_index_di
    WHERE
        ds >= '20240603' 
    ) b  
ON  a.shopid = b.shop_id AND a.material_code = b.material_code AND a.orderdate = b.order_data
;

SELECT  store_code
        ,material_code
        ,is_type
        ,ds
FROM    alg_prd.dwd_dishnew_bom_material_df
WHERE   ds >= '20240506'
AND     ds <= '20240519'
AND     is_type IN ('2','3')
;

SELECT 
    a.shopid,a.shopname,a.material_code,a.material_name,a.orderdate
    ,b.recommendnum,b.order_date_recommend_byyy,b.real_order
FROM 
    (SELECT 
        shopid,shopname,material_code,material_name,orderdate
    FROM 
        alg_prd.ads_material_recommend_num_di a 
    WHERE
        ds >= '20240506' AND ds <= '20240519' 
    AND SUBSTR(version,9,2) = '13'
    AND EXISTS (SELECT 1 FROM alg_prd.dwd_dishnew_bom_material_df b
    WHERE
        ds >= '20240506' AND ds <= '20240519' AND is_type IN ('2','3') AND a.store_code = b.store_code AND a.material_code = b.material_code AND a.orderdate = b.ds)
    ) a 
LEFT JOIN 
    (SELECT 
        *
    FROM 
        alg_prd.ads_seal_stock_all_index_di
    WHERE
        ds >= '20240506' 
    ) b  
ON  a.shopid = b.shop_id AND a.material_code = b.material_code AND a.orderdate = b.order_data
;