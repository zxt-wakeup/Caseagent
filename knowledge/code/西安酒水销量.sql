--odps sql 
--********************************************************************--
--创建时间:2023-04-17 09:52:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT ds,SUM(sale_quantity)
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a
WHERE a.ds >= 20220301
  AND a.ds <= 20220501
  AND dish_unicode IN (SELECT DISTINCT dish_unicode
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}'
                        AND is_delete = 'N' 
                        AND is_sale = 'Y'
                        AND dish_type_children_name = '啤酒')
  AND store_code in (SELECT store_code
                    FROM cmdm.dim_pub_store_basic 
                    WHERE ds = '${bizdate}' 
                    AND store_name like '西安%')
GROUP BY ds
;

SELECT  MAX(day_air_temperature) AS day_air_temperature
                    ,MIN(night_air_temperature) AS night_air_temperature
                    ,ds
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds >= 20190301
                    AND ds <= 20190501
                    AND store_code in (SELECT store_code
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = '${bizdate}' 
                                        AND store_name like '西安%')
                GROUP BY ds
;

SELECT distinct dish_name
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
  AND ds >= 20190301
  AND ds <= 20190601
  AND dish_name LIKE '%啤酒%'


SELECT ds,SUM(quantity) AS "啤酒销量"
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
  AND ds >= 20190301
  AND ds <= 20190601
  AND dish_name LIKE '%啤酒%'
group by ds
;

  AND dish_name in (SELECT DISTINCT dish_name
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}'
                        AND is_delete = 'N' 
                        AND is_sale = 'Y'
                        AND dish_type_children_name = '啤酒')
GROUP BY ds
;

SELECT *
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安十八店%'
  AND ds = 20190301
  ;


SELECT * FROM alg_prd.src_forecast_dish_classify_manual_df WHERE ds = 20230416;
SELECT * FROM alg_prd.src_forecast_dish_manual_df WHERE ds = 20230416;



-----查看历史节假日啤酒 红酒 饮料 销量有无明显变化
SELECT ds,SUM(quantity) AS "啤酒销量",COUNT(DISTINCT store_name) AS "门店数量",COUNT(DISTINCT pos_id) AS "桌数"
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
    --春节
  AND ds >= 20190101
  AND ds <= 20200210

  AND (dish_name LIKE '%小麦啤酒%' OR dish_name LIKE '%大麦啤酒%' OR dish_name LIKE '%青岛9度%')
group by ds
;

------白酒
SELECT ds,SUM(quantity) AS "白酒销量",COUNT(DISTINCT store_name) AS "门店数量"
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
  AND ds >= 20190101
  AND ds <= 20200229
  AND (dish_name LIKE '%小郎酒%' OR dish_name LIKE '%江小白%')
group by ds
;

------饮料
SELECT ds,SUM(quantity) AS "白酒销量",COUNT(DISTINCT store_name) AS "门店数量"
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
  AND ds >= 20190101
  AND ds <= 20200229
  AND (dish_name LIKE '%可乐%' OR dish_name LIKE '%雪碧%' OR dish_name LIKE '%冰峰%' OR dish_name LIKE '%王老吉%')
group by ds
;
------桌数
SELECT ds,COUNT(DISTINCT pos_id) AS "桌数"
FROM edw_prd.dwd_trd_order_di
WHERE store_name LIKE '西安%'
  AND ds >= 20190101
  AND ds <= 20200229 
group by ds
;

