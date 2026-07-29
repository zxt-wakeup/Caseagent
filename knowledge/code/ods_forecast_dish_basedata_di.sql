--odps sql 
--********************************************************************--
--author:刘杰
--create time:2022-08-12 11:26:14
--菜品每日销量基础数据
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.dish_unicode
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_unicode,mdm_dish_id,ds
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds = '${bizdate}'
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.ds
;
