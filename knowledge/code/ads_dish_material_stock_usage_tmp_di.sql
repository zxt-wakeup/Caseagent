--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2023-09-18 16:08:43
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=analysis_dish_material_data.py;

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
,md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_name = md.store_name
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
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
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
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
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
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
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
------非锅底类菜品
,tb_fgd AS (
    SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority,material_usage,material_usage_unit
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority,material_usage,material_usage_unit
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
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,material_usage as material_usage, unit_name as material_usage_unit 
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_consume_df 
                    WHERE 
                        ds = '20230921' AND dr ='N'
                    ) c
                ON  a.bom_relate_id = c.bom_relate_id
                AND a.rn = 1
                )
    WHERE rn1 = 1
    ),

result as (
    SELECT DISTINCT 
        a.store_code
        ,a.dish_unicode
        ,a.dish_code
        ,tb2.material_code
        ,tb2.material_name
        ,c.material_base_unit_code
        ,tb2.stock_usage
        ,tb2.stock_unit_code
        ,tb2.stock_unit
        ,tb2.material_usage
        ,tb2.material_usage_unit
        ,c.unit_denominator,c.unit_molecule,j.ds as calc_date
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
                JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
                ON tb2.material_code = c.material_code
                AND tb2.stock_unit_code = c.material_unit_code
                AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
                AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
                JOIN 
        priority e 
    ON  tb2.material_code = e.material_code AND a.store_code = e.store_code
    AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
    -- WHERE a.store_code='102244'
    -- and a.dish_code in ('13040001','90001639')
    -- and a.dish_unicode in ('30270','41072','41076','30374','30010')
    -- and c.material_code in ('4019163', '1000198', '3716285', '4028515')
)

INSERT OVERWRITE TABLE alg_prd.ads_dish_material_stock_usage_tmp_di PARTITION (ds='${bizdate}')
SELECT 
*
from
result
;



-- SELECT *
-- FROM
-- alg_prd.ads_dish_material_stock_usage_tmp_di
-- WHERE 
-- ds='20230917'
-- LIMIT 10
-- ;





-- drop table if EXISTS alg_prd.ads_dish_material_stock_usage_tmp_di;
-- CREATE TABLE alg_prd.ads_dish_material_stock_usage_tmp_di(
-- 	store_code  STRING COMMENT "门店",
--     dish_unicode  STRING COMMENT "菜品唯一编码",
-- 	dish_code  STRING COMMENT "菜品编码",
-- 	material_code  STRING COMMENT "物料",
-- 	material_name  STRING COMMENT "物料名",
-- 	material_base_unit_code  STRING COMMENT "基本单位code",
-- 	stock_usage  STRING COMMENT "库存单位用量",
-- 	stock_unit  STRING COMMENT "库存单位名称",
-- 	stock_unit_code  STRING COMMENT "库存单位code",
-- 	material_usage  STRING COMMENT "菜品库存单位用量",    
-- 	material_usage_unit  STRING COMMENT "菜品库存单位名称",   
--     unit_denominator  STRING COMMENT "分母",
-- 	unit_molecule  STRING COMMENT "分子",    
-- 	calc_date  STRING COMMENT "计算时间"
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品物料关系表');


-- drop table if EXISTS alg_prd.ads_dish_material_stock_usage_di;
-- CREATE TABLE alg_prd.ads_dish_material_stock_usage_di(
-- 	store_code  STRING COMMENT "门店",
--     dish_unicode  STRING COMMENT "菜品唯一编码",
-- 	dish_code  STRING COMMENT "菜品编码",
-- 	material_code  STRING COMMENT "物料",
-- 	material_name  STRING COMMENT "物料名",
-- 	material_base_unit_code  STRING COMMENT "基本单位code",
-- 	stock_usage  STRING COMMENT "库存单位用量",
-- 	stock_unit  STRING COMMENT "库存单位名称",
-- 	stock_unit_code  STRING COMMENT "库存单位code",
-- 	material_usage  STRING COMMENT "菜品库存单位用量",    
-- 	material_usage_unit  STRING COMMENT "菜品库存单位名称",   
--     unit_denominator  STRING COMMENT "分母",
-- 	unit_molecule  STRING COMMENT "分子",    
-- 	calc_date  STRING COMMENT "计算时间",
-- 	stock_usage_total  STRING COMMENT "总单位用量",
-- 	rate  STRING COMMENT "理论物料占比"
    
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品物料关系表');