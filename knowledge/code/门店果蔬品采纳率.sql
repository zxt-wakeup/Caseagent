--odps sql 
--********************************************************************--
--创建时间:2024-01-24 17:44:23
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,country_name,province_name,city_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = '${bizdate}'
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${bizdate}') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = '${bizdate}'
    )
,recommend_order AS 
    (SELECT SUBSTR(ds,1,8) AS ds ,store_code,material_code,recommendnum,store_name,material_name,recommendunitcode
    FROM alg_prd.ads_algo_material_recommend_check_df 
    WHERE SUBSTR(ds,1,8) >= '${start}' AND SUBSTR(ds,1,8) <= '${end}'  AND SUBSTR(ds,9,2) >12 AND SUBSTR(ds,9,2) <14
    AND store_name IN ('天津十五店','天津十六店','天津七店','天津九店','天津二十八店','黄骅一店','天津三十二店','北京八十二店','天津六店',
'天津十二店','天津二十四店','天津十三店','秦皇岛一店','唐山三店','天津十八店','天津二十七店','天津三十四店','天津八店',
'天津三十一店','天津二十一店','天津二十六店','天津三十店','天津三十三店','天津五店','天津三店') 
    AND material_code IN ('1012399','4228957','4027008','4027854','4700046','4507936','4027758','4032408',
'4700095','4016895','4732881','4032489','4034449','4028107','1000154','4000629',
'1013097','4025029','1000198','4032828')
    
    )
,real_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code,order_data  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order
        
    FROM  
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate}') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
)
,avg_out AS 
    (SELECT 
        shop_id,material_code,AVG(sale_quantity) AS sale_quantity
    FROM 
        (
    SELECT  shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,ROUND(SUM(NVL(change_amount,0)),2) AS sale_quantity
    FROM    udi.ods_chain_scm_material_change_record_df
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
    AND change_type = 'REDUCE_SALE' 
    AND     change_time BETWEEN '2024-01-13 08:00:00' AND '2024-01-19 08:00:00'
    GROUP BY shop_id
            ,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )
    GROUP BY shop_id,material_code
    )
,index AS 
    (SELECT 
        ds,store_name,material_code,simulation_inventory-reduce_sale_out AS shouq
    FROM 
        alg_prd.ads_seal_stock_all_index_di 
    WHERE 
        ds >= '20240113' 
    )
,spec AS 
    (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate}')
SELECT 
    a.store_name,a.material_name,a.material_code
    ,a.ds,NVL(a.recommendnum,0),NVL(c.real_order,0)
    ,d.unit_molecule/d.unit_denominator AS spec
    ,e.sale_quantity
    ,f.shouq
FROM 
    recommend_order a 
LEFT JOIN 
    store_information b   
ON  a.store_code = b.store_code 
LEFT JOIN 
    real_order c 
ON  a.ds = c.order_data
AND a.material_code = c.sap_product_code
AND b.customer_code = c.customer_code
LEFT JOIN 
    spec d 
ON  a.recommendunitcode = d.material_unit_code
AND a.material_code = d.material_code
LEFT JOIN 
    avg_out e 
ON  a.material_code = e.material_code
AND b.shop_id = e.shop_id
LEFT JOIN 
    index f 
ON  a.store_name = f.store_name
AND a.material_code = f.material_code
AND a.ds = TO_CHAR(DATEADD(TO_DATE(f.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd')
;


