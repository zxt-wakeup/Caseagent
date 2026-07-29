--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--odps sql 
--********************************************************************--
--创建时间:2023-06-05 16:34:14
--创建者:刘杰 
--所属主题：(例如：算法域)
--功能说明：
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH unit AS 
    (SELECT  
        material_base_unit_code
        ,material_unit_code 
        ,material_code 
        ,unit_denominator
        ,unit_molecule
    FROM    
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE   
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    )
,store AS 
    (SELECT  
        store_code
        ,store_name
        ,pos_store_id
        ,sap_store_id
        ,code
        ,city_name
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     hh = (SELECT  MAX(CAST(hh AS INT))
                       FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                        WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    ) 
        ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,order AS 
    (SELECT  
        d.store_code,b.sap_product_code AS material_code,c.material_base_unit_code
        ,CAST(SUM((ABS(b.real_ship_num) * unit_molecule) / unit_denominator) AS DOUBLE) as real_ship_num
    FROM    
        (SELECT  
            order_code,customer_code,receiver_time
        FROM    udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE   ds = ${today}
        AND     hh = (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = ${today})
        AND delivery_date >= DATEADD(TO_DATE(${today},'yyyymmdd'),-90,'dd')
        AND delivery_date < TO_DATE(${today},'yyyymmdd')
        ) a
    INNER JOIN  
        (SELECT  
            order_code,sap_product_code ,item_status ,NVL(real_ship_num,order_num) AS real_ship_num ,unit_no 
        FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE   ds = ${today}
        AND     hh = (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = ${today})
        AND item_status ='receipt'  
        ) b
    ON      a.order_code = b.order_code
    INNER JOIN 
        unit c
    ON  b.unit_no = c.material_unit_code
    AND b.sap_product_code = c.material_code
    INNER JOIN 
        store d 
    ON  a.customer_code = d.code
    WHERE   sap_product_code IN ('4027693','3004565','3003027','4025713') 
    GROUP BY 
        d.store_code,b.sap_product_code,c.material_base_unit_code
    )
,reduce AS 
    (SELECT 
        store_code,a.material_code
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as reduce_sale 
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        unit b 
    ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
    LEFT JOIN 
        store c  
    ON  a.shop_id = c.pos_store_id
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND change_time >= CONCAT(TO_CHAR(DATEADD(TO_DATE(${today},'yyyymmdd'),-90,'dd'),'yyyy-mm-dd'),' ','08:00:00') 
    GROUP BY store_code,a.material_code
    )
,tab_cou AS
    (SELECT 
        a.store_code
        ,CASE 
            WHEN a.dish_code IN ('01060061','01060064','70002027','01060062','90000179') THEN '4027693'
            WHEN a.dish_code = '90000258' THEN '3004565'
            WHEN a.dish_code = '01060115' THEN '3003027'
            WHEN a.dish_code = '70000630' THEN '4025713'
        END 
        AS material_code
        ,SUM(NVL(b.sale_quantity,0)) AS tab_cou
    FROM 
        (SELECT
            store_code,dish_unicode,mdm_dish_id,dish_code
        FROM cmdm.dim_itm_dish
        WHERE  
            dish_type IN ('1','2')
        AND is_delete = 'N' 
        AND 
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND dish_code IN ('01060061','01060064','70002027','01060062','90000179','90000258','01060115','70000630')
        ) a 
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE 
            ds >= TO_CHAR(DATEADD(TO_DATE(${today},'yyyymmdd'),-90,'dd'),'yyyymmdd')
        GROUP BY 
            dish_connect_stan_id   
        ) b
    ON a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY 
        a.store_code
        ,CASE 
            WHEN a.dish_code IN ('01060061','01060064','70002027','01060062','90000179') THEN '4027693'
            WHEN a.dish_code = '90000258' THEN '3004565'
            WHEN a.dish_code = '01060115' THEN '3003027'
            WHEN a.dish_code = '70000630' THEN '4025713'
        END 
    )
,tab_forecast AS 
    (SELECT 
        b.store_code,b.ds
        ,CASE 
            WHEN a.dish_code IN ('01060061','01060064','70002027','01060062','90000179') THEN '4027693'
            WHEN a.dish_code = '90000258' THEN '3004565'
            WHEN a.dish_code = '01060115' THEN '3003027'
            WHEN a.dish_code = '70000630' THEN '4025713'
        END 
        AS material_code
        ,SUM(NVL(b.forecast_qty,0)) AS tab_forecast
    FROM 
        (SELECT
            dish_unicode,dish_code
        FROM cmdm.dim_itm_dish
        WHERE  
            dish_type IN ('1','2')
        AND is_delete = 'N' 
        AND 
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND dish_code IN ('01060061','01060064','70002027','01060062','90000179','90000258','01060115','70000630')
        GROUP BY 
            dish_unicode,dish_code
        ) a 
    INNER JOIN 
        (SELECT  
            store_code --门店编码
            ,dish_unicode
            ,forecast_qty
            ,ds
        FROM    
            alg_prd.ads_forecast_dish_sale_evaluation_di
        WHERE   
            ds >= '${today}' AND model = 'final'
        ) b 
    ON  a.dish_unicode = b.dish_unicode
    GROUP BY 
        b.store_code,b.ds  
        ,CASE 
            WHEN a.dish_code IN ('01060061','01060064','70002027','01060062','90000179') THEN '4027693'
            WHEN a.dish_code = '90000258' THEN '3004565'
            WHEN a.dish_code = '01060115' THEN '3003027'
            WHEN a.dish_code = '70000630' THEN '4025713'
        END   
    )
INSERT OVERWRITE TABLE alg_prd.dwd_algo_material_soup_df PARTITION (ds)
SELECT 
    a.store_code
    ,a.material_code
    ,a.material_base_unit_code
    ,a.real_ship_num
    ,NVL(b.reduce_sale,0)
    ,c.tab_cou
    ,(real_ship_num-ABS(NVL(reduce_sale,0))) / tab_cou AS proportion
    ,d.ds AS forecast_date
    ,d.tab_forecast
    ,IF(a.material_code = '3004565',6,((real_ship_num-ABS(NVL(reduce_sale,0))) / tab_cou) * d.tab_forecast) 
    AS material_forecast
    ,d.ds
FROM 
    order a 
LEFT JOIN 
    reduce b   
ON  a.store_code = b.store_code 
AND a.material_code = b.material_code
INNER JOIN 
    tab_cou c 
ON  a.store_code = c.store_code
AND a.material_code = c.material_code
INNER JOIN 
    tab_forecast d 
ON  a.store_code = d.store_code
AND a.material_code = d.material_code    
;
