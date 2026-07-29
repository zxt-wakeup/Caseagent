--odps sql 
--********************************************************************--
--创建时间:2022-09-29 17:43:50
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH data_replace AS (
    SELECT 
        store_code,
        area_city_id,
        pro_id,
        day_of_week,
        dish_unicode,
        dish_type_children_code,
        sale_quantity,
        ds,
        ROW_NUMBER() OVER(PARTITION BY store_code,dish_unicode,day_of_week ORDER BY ds DESC) AS rn 
    FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di a 
    WHERE a.ds >= '${start}'
    AND a.ds < '${bizdate}'
  --AND a.store_code = '100668'
    AND NOT EXISTS(
                    SELECT 1 --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b
                    where a.ds = b.ds 
                    and b.source in ('manual','low_sale','cp')
                    AND ((a.store_code = b.store_code AND dish_code IS NULL) 
                            OR (b.store_code = '*' AND b.category = '*' AND b.dish_code = '*')
                            OR (a.store_code = b.store_code AND a.dish_unicode = b.dish_code) --此处黑名单为菜品短编码
                            )
                    )
    -- AND NVL(real_qty,0) > 5
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.area_city_id
    ,a.pro_id
    ,a.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL AND b3.dish_unicode IS NULL THEN a.sale_quantity ELSE nvl(c.sale_quantity,0) END AS sale_quantity
    ,GETDATE()
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di a
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag 
    FROM alg_prd.ods_black_list_day b
    WHERE store_code = '*' AND category = '*' AND dish_code = '*'
    AND ds = '${bizdate}'
    ) b1 
ON  a.ds = b1.flag
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag,store_code 
    FROM alg_prd.ods_black_list_day b
    WHERE category = '*' AND dish_code = '*'
    AND ds = '${bizdate}'
    ) b2 
ON  a.ds = b2.flag
AND a.store_code = b2.store_code
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag,store_code ,dish_code AS dish_unicode
    FROM alg_prd.ods_black_list_day b
    WHERE ds = '${bizdate}'
    AND dish_code <> '*'
    ) b3 
ON  a.ds = b3.flag
AND a.store_code = b3.store_code
AND a.dish_unicode = b3.dish_unicode
LEFT JOIN data_replace c
ON  a.store_code = c.store_code 
AND a.dish_unicode = c.dish_unicode
AND a.day_of_week = c.day_of_week
AND c.rn = 1
WHERE a.ds = '${bizdate}'
  --AND a.store_code = '100668'
;