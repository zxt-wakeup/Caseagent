--odps sql 
--********************************************************************--
--创建时间:2023-02-01 10:04:42
--创建者:孙文润 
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
        store_code,dish_unicode,is_dish_code,sale_quantity,person_cou,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day
        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_unicode,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM 
        alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
    WHERE ds >= '${start}'
    AND ds < '${bizdate}'    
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
    --AND ds NOT IN (SELECT adb_time 
    --                FROM edw_prd.dwd_black_list_day 
    --                WHERE store_code = '*' AND category = '*' AND dish_code = '*')
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_pocket_basedata_fix_di PARTITION (ds='${bizdate}')
SELECT 
    a.store_code
    ,a.dish_unicode
    ,a.is_dish_code
    --,IF(b.flag IS NULL,a.sale_quantity,c.sale_quantity) AS sale_quantity
    ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL AND b3.dish_unicode IS NULL THEN a.sale_quantity ELSE nvl(c.sale_quantity,0) END AS sale_quantity
    ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL AND b3.dish_unicode IS NULL THEN a.person_cou ELSE nvl(c.person_cou,0) END AS person_cou
    --,IF(b.flag IS NULL,a.person_cou,c.person_cou) AS person_cou
FROM 
    alg_prd.ods_forecast_dish_sale_pocket_basedata_di a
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
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code
AND  a.dish_unicode = c.dish_unicode
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'
;
