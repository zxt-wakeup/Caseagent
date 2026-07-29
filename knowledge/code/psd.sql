--@exclude_input=udi.ods_supply_scm_material_unit_conversion_view_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--功能说明：门店菜品销量psd
--加工逻辑：取门店近8周的工作日/节假日酒水销量，计算均值和方差
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT dish_code,material_code,material_name,standard_name,stock_usage
                            ,stock_unit_code,stock_unit --物料单位
                            ,dish_unicode,standard_relate_id
                        FROM (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                                ,b.stock_unit_code,b.stock_unit --物料单位
                                ,b.dish_unicode,b.standard_relate_id
                                ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                            FROM 
                                (SELECT 
                                    bom_relate_id,dish_code
                                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                                FROM 
                                    udi.src_aidish_pro_bom_area_df 
                                WHERE
                                    ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                                ) a 
                            INNER JOIN 
                                (SELECT 
                                    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                                    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                                FROM 
                                    udi.src_aidish_pro_bom_stock_consume_df 
                                WHERE 
                                    ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                                ) b
                            ON  a.bom_relate_id = b.bom_relate_id
                            AND a.rn = 1) AS a
                WHERE rn1 = 1)
,xp AS (SELECT store_code
              ,dish_unicode
        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
        WHERE ds = '${bizdate}'
        AND forecast_date = replace(SUBSTR(dateadd(to_date(ds, 'yyyymmdd'), 1, 'dd'),1,10),'-','')
        AND source = 'lgbm_new_dish')
,xpwl AS (SELECT xp.store_code,tb.material_code
        FROM xp
        JOIN tb
        ON xp.dish_unicode = tb.dish_unicode
        GROUP BY xp.store_code,tb.material_code
        )
,material_inventory AS 
    (SELECT 
        shop_id,material_code,ds
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-55,'dd'),'yyyymmdd')
    AND surplus_available_stock > 0    
    )
,store AS 
    (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_status'))
,mwl AS (SELECT 
            a.store_code,tb.material_code,tb.material_name,stock_unit_code,a.ds
            ,IF(a.wk >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
            --,SUM(sale_quantity*standard_code) AS sale_quantity
            ,CAST (SUM(IF(NVL(sale_quantity,0)>=0,NVL(sale_quantity,0),0) * NVL(tb.stock_usage,0)) AS FLOAT) AS sale_quantity
        FROM
            (SELECT 
                store_code,dish_unicode,sale_quantity,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wk
            FROM     
                alg_prd.ods_forecast_dish_sale_basedata_di a                             
            WHERE     
                ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-55,'dd'),'yyyymmdd')
            AND ds <= '${bizdate}'  
            AND store_code = '100644'
            AND EXISTS(SELECT 1
                        FROM cmdm.dim_itm_dish itm
                        WHERE itm.ds = '${bizdate}'
                        AND itm.dish_type IN ('1','2')
                        --AND itm.dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类')
                        --AND itm.dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','饮料')
                        AND itm.is_sale = 'Y'
                        AND itm.is_delete = 'N'
                        AND a.dish_unicode = itm.dish_unicode
                        )
            AND a.store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        --AND country_name LIKE '%中国%'
                        AND store_type='大陆'
                        )
            ) a  
        INNER JOIN 
            (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
        ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
        INNER JOIN tb 
        ON a.dish_unicode = tb.dish_unicode
        INNER JOIN 
            store e
        ON a.store_code = e.store_code
        INNER JOIN 
            material_inventory d 
        ON e.pos_store_id = d.shop_id
        AND tb.material_code = d.material_code
        AND a.ds = d.ds
        WHERE a.store_code IS NOT NULL
        GROUP BY 
            a.store_code,tb.material_code,tb.material_name,tb.stock_unit_code,a.ds
            ,IF(a.wk>= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') 
            
        )
,xp_b AS (SELECT  store_code,material_code
         FROM xpwl
         WHERE 
         )

SELECT parent_category_id,shop_id,material_code,is_abc
FROM alg_prd.dwd_algo_material_grading_wi
WHERE ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
  

--INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_psd_di PARTITION (ds = '${bizdate}')
SELECT 
     a.store_code
    ,a.material_code
    ,a.material_name
    ,a.material_base_unit_code
    ,TO_CHAR(b.date_time,'yyyymmdd') AS biz_date
    ,CAST(avg AS float) AS sale_avg
    ,CAST(sd AS float) AS sale_standard
    ,'${bizdate}' AS calc_date
    ,GETDATE()    AS etl_time
FROM
    (SELECT 
        store_code
        ,a.material_code,a.material_name,b.material_base_unit_code
        ,day_type,ROUND(AVG((sale_quantity * unit_molecule )/ unit_denominator),2) AS avg,ROUND(stddev((sale_quantity* unit_molecule )/ unit_denominator),2) AS sd
    FROM
        (SELECT  store_code,material_code,material_name,stock_unit_code,ds,day_type,sale_quantity
         FROM mwl --剔除新品物料
         WHERE NOT EXISTS(SELECT 1 FROM )
        ) AS a
    INNER JOIN 
        edw_prd.dws_itm_scm_material_unit_conversion_df AS b --基本单位
    ON a.material_code = b.material_code
    AND a.stock_unit_code = b.material_unit_code
    AND b.ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df')
    GROUP BY 
        a.store_code,a.material_code,a.material_name,material_base_unit_code,day_type
    ) a 
INNER JOIN 
    (SELECT 
        date_time,holiday_type 
        ,IF(WEEKDAY(date_time) = 4 OR holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
    FROM cmdm.dim_date_ya
    WHERE 
        date_time > TO_DATE('${bizdate}','yyyymmdd')
    AND date_time <= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd')
    ) b 
ON  a.day_type = b.day_type

;




SELECT * FROM alg_prd.dwd_itm_dish_level_abc_wi
WHERE ws = 20230409
;

---找到新品菜品
---找到新品菜品对应物料
---找到新品菜品对应物料同一分类的B类品
---找到新品菜品对应物料同一分类的B类品平均值
---找到新品菜品对应物料同一分类的B类品平均值*变异系数

WITH tb AS (SELECT dish_code,material_code,material_name,standard_name,stock_usage
                            ,stock_unit_code,stock_unit --物料单位
                            ,dish_unicode,standard_relate_id
                        FROM (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                                ,b.stock_unit_code,b.stock_unit --物料单位
                                ,b.dish_unicode,b.standard_relate_id
                                ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                            FROM 
                                (SELECT 
                                    bom_relate_id,dish_code
                                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                                FROM 
                                    udi.src_aidish_pro_bom_area_df 
                                WHERE
                                    ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                                ) a 
                            INNER JOIN 
                                (SELECT 
                                    bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                                    ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                                FROM 
                                    udi.src_aidish_pro_bom_stock_consume_df 
                                WHERE 
                                    ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                                ) b
                            ON  a.bom_relate_id = b.bom_relate_id
                            AND a.rn = 1) AS a
                WHERE rn1 = 1)
,xp AS (SELECT store_code
              ,dish_unicode
        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
        WHERE ds = '${bizdate}'
        AND forecast_date = replace(SUBSTR(dateadd(to_date(ds, 'yyyymmdd'), 1, 'dd'),1,10),'-','')
        AND source = 'lgbm_new_dish')
,xpwl AS (SELECT xp.store_code,tb.material_code
        FROM xp
        JOIN tb
        ON xp.dish_unicode = tb.dish_unicode
        GROUP BY xp.store_code,tb.material_code
        )
SELECT *
FROM xpwl
;

--物料编码、物料名称和一二级分类
SELECT material_code AS "物料编码"
      ,parent_category_id
 FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = 20230413
;