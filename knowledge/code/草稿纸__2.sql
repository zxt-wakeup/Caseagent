--数据留存
DROP TABLE liuj_001;
CREATE TABLE liuj_001 LIFECYCLE 10 AS 
SELECT * 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
;

DROP TABLE liuj_003;
CREATE TABLE liuj_003 LIFECYCLE 10 AS 
SELECT  *
FROM    alg_prd.dwd_forecast_dish_sale_data_di
WHERE   ds = '${bizdate}'
;
DROP TABLE liuj_0041;
CREATE TABLE liuj_0041 LIFECYCLE 10 AS 
SELECT  *
FROM    udi.src_aidish_pro_bom_area_df
WHERE   ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
;
DROP TABLE liuj_0051;
CREATE TABLE liuj_0051 LIFECYCLE 10 AS 
SELECT  *
FROM    udi.src_ipms_pro_bom_material_df
WHERE   ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
;
DROP TABLE liuj_0061;
CREATE TABLE liuj_0061 LIFECYCLE 10 AS 
SELECT  *
FROM    udi.src_aidish_pro_bom_stock_consume_df
WHERE   ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df')
;



SELECT  *
FROM    alg_prd_dev.liuj_001
WHERE store_code = '117315' 
-- AND dish_unicode = '1009000'
AND material_code = '4047590';

SELECT  *
FROM    alg_prd.dwd_material_relate_priority_df
WHERE   ds = '20241014'
AND store_code = '117315' 
-- AND dish_unicode = '1009000'
AND material_code = '4047590';


SELECT  *
FROM    alg_prd_dev.liuj_003
WHERE   store_code = '117315'
AND     material_code IN (
            SELECT  material_code
            FROM    alg_prd_dev.liuj_001
            WHERE   store_code = '117315'
            AND     dish_unicode = '1009000'
        ) 
;

SELECT  *
FROM    alg_prd.dwd_forecast_dish_sale_data_di
WHERE   ds = '${bizdate}'
AND   store_code = '117315'
AND     material_code IN (
            SELECT  material_code
            FROM    alg_prd_dev.liuj_001
            WHERE   store_code = '117315'
            AND     dish_unicode = '1009000'
        ) 
;



