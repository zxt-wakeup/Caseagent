（一）桌数预测
1.26~2.1 春运开始
2.1~2.8 春节前
2.9~2.17 春节期间
2.18~2.25 春节后
1.不同线级城市桌数预测的情况（大盘）
2.智能开货门店所在线级城市的预测
3.智能开货城市级别预测
4.智能开货门店的


----1 2
WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安三十三店','西安四十二店',
                        '西安二十九店','西安十九店','西安二十店','西安二十二店','西安三十四店','西安五十三店','西安十店',
                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店','西安四十八店','西安五十五店',
                        '西安六十店','西安六十四店','宝鸡一店','西安二十八店','西安四十九店','北京八十二店','北京二十六店',
                        '北京六十店','北京六十一店','北京一百零三店','北京一百零八店','北京三店','北京十七店','北京十九店',
                        '北京三十五店','北京五十店','北京五十一店','北京五十五店','北京九十三店','北京七十五店','天津六店',
                        '天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','秦皇岛一店','天津二十七店',
                        '天津三十六店','天津三十一店','天津十九店','天津十三店','黄骅一店','唐山一店','唐山三店','天津四店',
                        '天津五店','天津七店','天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店',
                        '重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','重庆三十二店','万州一店')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
SELECT a.ds AS "业务日期"
      ,st.area_level AS "城市级别"
      ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,ROUND(ABS(SUM(a.real_qty)-SUM(a.forecast_qty))/SUM(real_qty),2) AS "店均偏差率"
      ,CASE WHEN a.ds >= 20240126 AND a.ds <= 20240201 THEN "春运开始"
            WHEN a.ds >= 20240202 AND a.ds <= 20240208 THEN "春节前"
            WHEN a.ds >= 20240209 AND a.ds <= 20240217 THEN "春节期间"
            WHEN a.ds >= 20240218 AND a.ds <= 20240225 THEN "春节后"
        ELSE NULL END AS "时间段"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level
WHERE a.ds >= 20240126
  AND a.ds <= 20240218
  AND model = 'final'
  AND real_qty > 10
  AND st.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY a.ds,st.area_level,tb.area_level
;



----3
WITH tb AS (
    SELECT city_name
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安三十三店','西安四十二店',
                        '西安二十九店','西安十九店','西安二十店','西安二十二店','西安三十四店','西安五十三店','西安十店',
                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店','西安四十八店','西安五十五店',
                        '西安六十店','西安六十四店','宝鸡一店','西安二十八店','西安四十九店','北京八十二店','北京二十六店',
                        '北京六十店','北京六十一店','北京一百零三店','北京一百零八店','北京三店','北京十七店','北京十九店',
                        '北京三十五店','北京五十店','北京五十一店','北京五十五店','北京九十三店','北京七十五店','天津六店',
                        '天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','秦皇岛一店','天津二十七店',
                        '天津三十六店','天津三十一店','天津十九店','天津十三店','黄骅一店','唐山一店','唐山三店','天津四店',
                        '天津五店','天津七店','天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店',
                        '重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','重庆三十二店','万州一店')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY city_name
)
SELECT a.ds AS "业务日期"
      ,st.city_name AS "自动开货门店所在城市"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,ROUND(ABS(SUM(a.real_qty)-SUM(a.forecast_qty))/SUM(real_qty),2) AS "店均偏差率"
      ,CASE WHEN a.ds >= 20240126 AND a.ds <= 20240201 THEN "春运开始"
            WHEN a.ds >= 20240202 AND a.ds <= 20240208 THEN "春节前"
            WHEN a.ds >= 20240209 AND a.ds <= 20240217 THEN "春节期间"
            WHEN a.ds >= 20240218 AND a.ds <= 20240225 THEN "春节后"
        ELSE NULL END AS "时间段"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.city_name = st.city_name
WHERE a.ds >= 20240126
  AND a.ds <= 20240218
  AND model = 'final'
  AND real_qty > 10
GROUP BY a.ds,st.city_name,tb.city_name
;



----4
WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安三十三店','西安四十二店',
                        '西安二十九店','西安十九店','西安二十店','西安二十二店','西安三十四店','西安五十三店','西安十店',
                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店','西安四十八店','西安五十五店',
                        '西安六十店','西安六十四店','宝鸡一店','西安二十八店','西安四十九店','北京八十二店','北京二十六店',
                        '北京六十店','北京六十一店','北京一百零三店','北京一百零八店','北京三店','北京十七店','北京十九店',
                        '北京三十五店','北京五十店','北京五十一店','北京五十五店','北京九十三店','北京七十五店','天津六店',
                        '天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','秦皇岛一店','天津二十七店',
                        '天津三十六店','天津三十一店','天津十九店','天津十三店','黄骅一店','唐山一店','唐山三店','天津四店',
                        '天津五店','天津七店','天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店',
                        '重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','重庆三十二店','万州一店')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT a.ds AS "业务日期"
      ,st.store_code AS "自动开货门店"
      ,st.store_name AS "自动开货门店"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,ROUND(ABS(SUM(a.real_qty)-SUM(a.forecast_qty))/SUM(real_qty),2) AS "店均偏差率"
      ,CASE WHEN a.ds >= 20240126 AND a.ds <= 20240201 THEN "春运开始"
            WHEN a.ds >= 20240202 AND a.ds <= 20240208 THEN "春节前"
            WHEN a.ds >= 20240209 AND a.ds <= 20240217 THEN "春节期间"
            WHEN a.ds >= 20240218 AND a.ds <= 20240225 THEN "春节后"
        ELSE NULL END AS "时间段"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.store_code = st.store_code
WHERE a.ds >= 20240126
  AND a.ds <= 20240218
  AND model = 'final'
  AND real_qty > 10
GROUP BY a.ds,st.store_code,st.store_name
;
 
---品类预测

WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安三十三店','西安四十二店',
                        '西安二十九店','西安十九店','西安二十店','西安二十二店','西安三十四店','西安五十三店','西安十店',
                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店','西安四十八店','西安五十五店',
                        '西安六十店','西安六十四店','宝鸡一店','西安二十八店','西安四十九店','北京八十二店','北京二十六店',
                        '北京六十店','北京六十一店','北京一百零三店','北京一百零八店','北京三店','北京十七店','北京十九店',
                        '北京三十五店','北京五十店','北京五十一店','北京五十五店','北京九十三店','北京七十五店','天津六店',
                        '天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','秦皇岛一店','天津二十七店',
                        '天津三十六店','天津三十一店','天津十九店','天津十三店','黄骅一店','唐山一店','唐山三店','天津四店',
                        '天津五店','天津七店','天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店',
                        '重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','重庆三十二店','万州一店')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
 SELECT a.ds,
  adb_time AS "开货日期",
  parent_category_id AS "品类编码",
  parent_category_name AS "品类名称",
  ABS(SUM(mat_qty-material_qty)/SUM(mat_qty)) AS "物料预测准确率",
  SUM(mat_qty-material_qty)/SUM(mat_qty) AS "物料预测准确率"
      ,CASE WHEN a.ds >= 20240126 AND a.ds <= 20240201 THEN "春运开始"
            WHEN a.ds >= 20240202 AND a.ds <= 20240208 THEN "春节前"
            WHEN a.ds >= 20240209 AND a.ds <= 20240217 THEN "春节期间"
            WHEN a.ds >= 20240218 AND a.ds <= 20240225 THEN "春节后"
        ELSE NULL END AS "时间段"
 FROM alg_prd.ads_jxc_inventory_sales_warning_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
WHERE a.ds >= 20240126
  AND a.ds <= 20240217
  GROUP BY a.ds,
  adb_time,
  parent_category_id,
  parent_category_name
 ;

--给品类物料数量

WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN ('西安十一店','西安二十六店','西安三十八店','西安四十七店','西安二店','西安三十三店','西安四十二店',
                        '西安二十九店','西安十九店','西安二十店','西安二十二店','西安三十四店','西安五十三店','西安十店',
                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店','西安四十八店','西安五十五店',
                        '西安六十店','西安六十四店','宝鸡一店','西安二十八店','西安四十九店','北京八十二店','北京二十六店',
                        '北京六十店','北京六十一店','北京一百零三店','北京一百零八店','北京三店','北京十七店','北京十九店',
                        '北京三十五店','北京五十店','北京五十一店','北京五十五店','北京九十三店','北京七十五店','天津六店',
                        '天津八店','天津二十四店','天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店','秦皇岛一店','天津二十七店',
                        '天津三十六店','天津三十一店','天津十九店','天津十三店','黄骅一店','唐山一店','唐山三店','天津四店',
                        '天津五店','天津七店','天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店',
                        '天津三十二店','天津三十五店','武汉三十七店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店',
                        '重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','重庆三十二店','万州一店')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
 SELECT parent_category_name,COUNT(DISTINCT material_code)
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
 WHERE ds = 20240217
 GROUP BY parent_category_name
 ;