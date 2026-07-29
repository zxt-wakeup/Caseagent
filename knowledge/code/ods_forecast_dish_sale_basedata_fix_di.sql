--odps sql 
--********************************************************************--
--创建时间:2022-09-21 15:55:28
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH data_replace AS 
    (SELECT 
        store_code,dish_unicode,sale_quantity,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day
        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_unicode,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM 
        alg_prd.ods_forecast_dish_sale_basedata_di
    WHERE ds >= '${start}'
    AND ds < '${bizdate}'
    AND ds NOT IN (SELECT adb_time 
                    FROM edw_prd.dwd_black_list_day 
                    WHERE store_code = '*' AND category = '*' AND dish_code = '*')
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_basedata_fix_di PARTITION (ds='${bizdate}',cycle='1')
SELECT 
    a.store_code
    ,a.dish_unicode
    ,IF(b.flag IS NULL,a.sale_quantity,c.sale_quantity) AS sale_quantity
FROM 
    alg_prd.ods_forecast_dish_sale_basedata_di a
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
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'
;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_basedata_fix_di PARTITION (ds='${bizdate}',cycle='7')
SELECT
    a.store_code
    ,a.dish_unicode
    ,a.sale_quantity
FROM 
    (SELECT 
        store_code,dish_unicode
        ,REGEXP_REPLACE(CONCAT_WS(',',SORT_ARRAY(
            COLLECT_LIST(CONCAT_WS(':',ds, CAST(NVL(sale_quantity,'0') AS BIGINT ))))),'\\d{8}:','') 
            AS sale_quantity
        ,SUM(NVL(sale_quantity,'0')) 
            AS sum_sale_quantity
    FROM     
        alg_prd.ods_forecast_dish_sale_basedata_fix_di a                            
    WHERE    
        ds >= '${ds_begin}' AND ds <= '${ds_end}'  
    AND cycle = '1'      
    GROUP BY 
        store_code,dish_unicode
    ) a
INNER JOIN 
    (SELECT 
        store_code,dish_unicode
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND is_sale = 'Y' 
    AND ds = '${bizdate}'
    AND store_code is NOT NULL 
    AND (dish_type_children_name IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')
    OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
    GROUP BY 
        store_code,dish_unicode
    ) b
ON  a.dish_unicode = b.dish_unicode 
AND a.store_code = b.store_code
INNER JOIN 
    (SELECT DISTINCT store_code FROM cmdm.dim_pub_store_basic_simple WHERE ds = '${bizdate}' AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))) c
ON  a.store_code = c.store_code
WHERE 
    a.sum_sale_quantity > 0
;
