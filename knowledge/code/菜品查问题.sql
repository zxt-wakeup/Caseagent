--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--odps sql 
--********************************************************************--
--创建时间:2023-06-30 16:11:35
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（菜品_非锅底 转换分支）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH 
------排除成品菜
cpc AS (SELECT 
            store_code,material_code 
        FROM alg_prd.dwd_algo_ikms_material_forecast_df 
        WHERE ds = MAX_PT ('alg_prd.dwd_algo_ikms_material_forecast_df')
        GROUP BY 
            store_code,material_code
        
)
------门店区域BOM
,md AS (SELECT a.store_code,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    AND a.nation_code = 'CN'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    AND a.nation_code = 'CN'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0
                GROUP BY dish_code,material_code)
------优先级
, priority AS (SELECT 
    b.store_code,a.sap_code AS material_code,NVL(c.surplus_available_stock,-9999) AS surplus_available_stock,d.grounding_time
FROM
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') AND status = 1
    GROUP BY 
        customer_code,sap_code
    ) a 
INNER JOIN 
    (SELECT  
        store_code,pos_store_id,code
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) b
ON  a.customer_code = b.code
LEFT JOIN 
    (SELECT shop_id,material_code,surplus_available_stock FROM alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = MAX_PT ('alg_prd.src_seal_stock_scm_inventory_12_df') AND dr = 'N' 
    ) c 
ON  b.pos_store_id = c.shop_id AND a.sap_code = c.material_code
LEFT JOIN 
    (SELECT shop_id,material_code,grounding_time FROM alg_prd.src_sealstock_scm_material_grounding_history_hf WHERE ds = MAX_PT ('src_sealstock_scm_material_grounding_history_hf')) d 
ON  b.pos_store_id = d.shop_id AND a.sap_code = d.material_code)
------非锅底类菜品
,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)



SELECT 
    a.store_code,tb2.material_code,tb2.material_name,c.material_base_unit_code,a.adb_time
    ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
    ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
    ,ROW_NUMBER() OVER (PARTITION BY a.store_code,a.dish_unicode,tb2.materia_relate_id,a.adb_time ORDER BY CAST (tb2.priority AS INT) DESC, IF(e.grounding_time IS NULL,0,1) DESC ,NVL(e.surplus_available_stock,0) DESC) rn 
FROM
( SELECT store_code            --门店编码
                        ,REPLACE(dish_unicode,'pg_','') AS dish_unicode
                        ,adb_time
                        ,dish_code
                        ,SUM(forecast_qty) AS forecast_qty
                        ,version
                        ,ds
                    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                    WHERE ds > '${bizdate}'
                    AND ds <= '${bizdate_8}'
                    AND model = 'final'
                    AND dish_type_children_code <> '19999'
                    AND replace(dish_unicode,'pg_','') not in (select dish_unicode from alg_prd.ads_forecast_dish_sale_evaluation_di WHERE ds > '${bizdate}'
                                                                AND ds <= '${bizdate_8}'
                                                                AND model = 'final'
                                                                AND dish_type_children_code = '19999'
                                                                GROUP BY 
                                                                dish_unicode
                                                            )
                    GROUP BY store_code,REPLACE(dish_unicode,'pg_',''),dish_code,adb_time,version,ds) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND a.store_code = tb2.store_code
            LEFT JOIN loss
             ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
            JOIN (SELECT forecast_date,ds
                        FROM (SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                            FROM alg_prd.dws_forecast_dish_sale_result_di
                            WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                            AND forecast_date > '${bizdate}'
                            AND forecast_date <= '${bizdate_8}'
                            group by forecast_date,ds)
                        WHERE rn1 = 1) AS j
            ON j.forecast_date = a.ds
            --JOIN udi.ods_supply_scm_material_unit_conversion_view_df AS c --基本单位
            JOIN edw_prd.dws_itm_scm_material_unit_conversion_df AS c --基本单位
            ON tb2.material_code = c.material_code
            AND tb2.stock_unit_code = c.material_unit_code
            AND c.ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df') 
            --WHERE a.store_code in ('101299','109581','101275','108350')
            --AND tb.stock_unit is null
            --AND a.dish_type_children_code IN ('4567','19999') --目前只看酒水和锅底
            --AND a.dish_type_children_code IN ('4567','1301') --目前只看酒水和饮料
            --WHERE a.store_code = '100644'
            AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
            JOIN 
    priority e 
ON  tb2.material_code = e.material_code AND a.store_code = e.store_code
WHERE a.store_code = '101139'
AND a.dish_unicode = '33050';
