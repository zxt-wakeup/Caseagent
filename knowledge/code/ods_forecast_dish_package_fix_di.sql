--odps sql 
--********************************************************************--
--创建时间:2023-03-27 10:13:41
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（活动套餐基础数据修正表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH data_replace AS 
    (SELECT 
         store_code --门店编码',
        ,act_dish_code --套餐菜品编码',
        ,real_qty
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day
        ,ROW_NUMBER() OVER(PARTITION BY store_code,act_dish_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM 
        alg_prd.ods_forecast_dish_package_di
    WHERE ds < '${bizdate}'
    AND type = 'rollup'
    AND ds NOT IN (SELECT adb_time 
                    FROM edw_prd.dwd_black_list_day 
                    WHERE store_code = '*' AND category = '*' AND dish_code = '*')
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_package_fix_di PARTITION (ds='${bizdate}',type = 'rollup')
SELECT   a.store_code --门店编码',
        ,a.adb_time --业务日期',
        ,a.act_dish_code --套餐菜品编码',
        ,a.act_dish_name --套餐菜品名称',
        ,a.act_dish_type --套餐类型编码',
        ,a.dish_unicode --菜品唯一编码',
        ,a.dish_code --菜品编码',
        ,a.dish_name --菜品名称',
        ,a.dish_type_children_code --菜品小类编码',
        ,a.dish_type_children_name --菜品小类名称',
        ,a.sale_today --套餐售卖第N天',
        ,a.sale_cycle --套餐售卖周期',
        ,a.sale_total --套餐售卖总天数',
        ,WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) week_day --周几
        ,a.area_city_id --城市id',
        ,a.pro_id --省份id',
    ,IF(b.flag IS NULL,a.real_qty,c.real_qty) AS real_qty
FROM 
    alg_prd.ods_forecast_dish_package_di a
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
AND  a.act_dish_code = c.act_dish_code
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'
    AND type = 'rollup'
;