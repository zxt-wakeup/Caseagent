--odps sql 
--********************************************************************--
--创建时间:2023-06-27 09:50:17
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20230620
  AND store_code = '111735'
  AND material_code = '3002928'
;













WITH tb AS (
SELECT materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id
           ,b.materia_relate_id,b.material_code,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code,taste_relate_id ORDER BY CAST (b.stock_usage AS INT) DESC) rn1

    FROM(SELECT a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id
        FROM(SELECT 
                bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type ASC) rn 
            FROM 
                udi.src_aidish_pro_bom_area_df --BOM区域
            WHERE
                ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
                --AND dish_code = '01060061'
            ) a 
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            ,priority
            ,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = 'C315576168000000800000000016E000'
        ) b
    ON  a.relate_id = b.materia_relate_id
    AND b.rn1 = 1
    --ON a.bom_relate_id = b.bom_relate_id
    --WHERE dish_unicode = '13105'
    )
    WHERE rn1 = 1
    )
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


SELECT a.dish_unicode,a.id,
    a.store_code,tb.material_code,tb.material_name,c.material_base_unit_code,a.adb_time
    ,forecast_qty
    ,tz_qty
    ,dl_ro
    ,practice_all
    ,tb.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
    ,ROW_NUMBER() OVER (PARTITION BY a.store_code,a.dish_unicode,tb.materia_relate_id,a.adb_time ORDER BY IF(e.grounding_time IS NULL,0,1) DESC ,NVL(e.surplus_available_stock,0) DESC) rn 
FROM ( SELECT a.store_code
          ,a.dish_unicode
          ,a.adb_time
          ,a.forecast_qty AS tz_qty
          ,gd.dl_ro
          ,a.forecast_qty*gd.dl_ro AS forecast_qty
          ,gd.id
          ,gd.practice_all
          ,a.version
          ,a.ds        
    FROM (SELECT a.store_code         --门店编码
                ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                ,a.adb_time
                ,SUM(a.forecast_qty) AS forecast_qty
                ,a.version
                ,a.ds
            FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
            WHERE a.ds > '${bizdate}'
            AND a.ds <= '${bizdate_8}'
            AND a.model = 'final'
            --AND a.dish_unicode = '13105'
            --AND a.store_code = '100644'
            AND a.dish_type_children_code = '19999' --限制锅底类
            GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),a.adb_time,a.version,a.ds
            ) AS a   
        LEFT JOIN alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
               ON a.store_code = gd.store_code
              AND a.dish_unicode = gd.dish_unicode
              AND gd.practice_all <> '00' --口味锅底
              AND gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')        
        ) AS a
LEFT JOIN tb 
 ON a.dish_unicode = tb.dish_unicode
AND a.id = tb.taste_relate_id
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
 ON tb.material_code = c.material_code
AND tb.stock_unit_code = c.material_unit_code
AND c.ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df') 
--WHERE a.store_code in ('101299','109581','101275','108350')
--AND tb.stock_unit is null
--AND a.dish_type_children_code IN ('4567','19999') --目前只看酒水和锅底
--AND a.dish_type_children_code IN ('4567','1301') --目前只看酒水和饮料
--WHERE a.store_code = '120441'
AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb.stock_usage,0) AS FLOAT) >= 0
JOIN 
    priority e 
ON  tb.material_code = e.material_code AND a.store_code = e.store_code
WHERE a.store_code = '111735'
  --AND rn = 1
  AND a.dish_unicode = '13105'




SELECT *
FROM alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
WHERE  gd.practice_all <> '00' --口味锅底
              AND gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')
  AND store_code = '111735'
  AND dish_unicode = '13105'
;

SELECT *
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE store_code = '111735'
  AND material_code = '3002928'
  AND ds = 20230626
  ;








SELECT rn1,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id
           ,b.materia_relate_id,b.material_code,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1

    FROM(SELECT a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id
        FROM(SELECT 
                bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type ASC) rn 
            FROM 
                udi.src_aidish_pro_bom_area_df --BOM区域
            WHERE
                ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
                --AND dish_code = '01060061'
            ) a 
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            ,priority
            ,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = 'C315576168000000800000000016E000'
        ) b
    ON  a.relate_id = b.materia_relate_id
    AND b.rn1 = 1
    --ON a.bom_relate_id = b.bom_relate_id
    --WHERE dish_unicode = '13105'
    )
    WHERE material_code = '3002928'