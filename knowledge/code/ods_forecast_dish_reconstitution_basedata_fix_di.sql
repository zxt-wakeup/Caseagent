--odps sql 
--********************************************************************--
--创建时间:2023-02-24 18:22:37
--创建者:孙文润 
--所属主题：算法域
--功能说明：菜品销量预测清洗表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH data_replace AS 
    (SELECT 
        store_code,area_city_id,pro_id,day_of_week,dish_unicode,dish_type_children_code,table_cou_r,table_cou_f,sale_quantity,ds
        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_unicode,day_of_week ORDER BY ds DESC) AS rn 
    FROM 
        alg_prd.ods_forecast_dish_reconstitution_basedata_di
    WHERE ds >= '${start}'
    AND ds < '${bizdate}'
    AND ds NOT IN (SELECT adb_time 
                    FROM edw_prd.dwd_black_list_day 
                    WHERE store_code = '*' AND category = '*' AND dish_code = '*')
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_reconstitution_basedata_fix_di PARTITION (ds='${bizdate}')
SELECT 
     a.store_code
    ,a.area_city_id
    ,a.pro_id
    ,a.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,IF(b.flag IS NULL,a.table_cou_r,c.table_cou_r) AS table_cou_r
    ,IF(b.flag IS NULL,a.table_cou_f,c.table_cou_f) AS table_cou_f
    ,IF(b.flag IS NULL,a.sale_quantity,c.sale_quantity) AS sale_quantity
FROM 
    alg_prd.ods_forecast_dish_reconstitution_basedata_di a
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag 
    FROM edw_prd.dwd_black_list_day 
    WHERE store_code = '*' AND category = '*' AND dish_code = '*'
    AND TO_DATE('${bizdate}','yyyymmdd') = TO_DATE(adb_time,'yyyymmdd')
    ) b 
ON  a.ds = b.flag
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code
AND  a.dish_unicode = c.dish_unicode
AND c.rn = 1
AND a.day_of_week = c.day_of_week
WHERE 
    a.ds = '${bizdate}'
;