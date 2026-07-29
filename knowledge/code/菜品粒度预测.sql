 
SELECT  
dish_unicode,mdm_dish_id
            FROM    cmdm.dim_itm_dish
            WHERE   dish_type IN ('1','2')
            AND     is_delete = 'N'
            AND     is_sale = 'Y'
            and ds = '${bizdate}'
            GROUP BY dish_unicode,mdm_dish_id;

---
SELECT
    dish_unicode,
    COUNT(DISTINCT mdm_dish_id) AS mdm_cnt
FROM cmdm.dim_itm_dish
WHERE dish_type IN ('1','2')
  AND is_delete = 'N'
  AND is_sale = 'Y'
  AND ds = '${bizdate}'
GROUP BY dish_unicode
HAVING COUNT(DISTINCT mdm_dish_id) > 1;

---
SELECT
    mdm_dish_id,
    COUNT(DISTINCT pos_store_id) AS unicode_cnt
FROM cmdm.dim_itm_dish
WHERE dish_type IN ('1','2')
  AND is_delete = 'N'
  AND is_sale = 'Y'
  AND ds = '${bizdate}'
GROUP BY mdm_dish_id
HAVING COUNT(DISTINCT pos_store_id) > 1;



--- 外卖预测模型
SELECT
 store_code,dish_unicode,dish_name,
 a.for_qty,a.rel_qty
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS "正向偏差"
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS "负向偏差"
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS "综合偏差"
    ,SUM(IF(a.for_qty-a.rel_qty>5 AND (a.for_qty-a.rel_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.rel_qty-a.for_qty>5 AND (a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.rel_qty-a.for_qty)>5 AND ABS(a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
 FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds = '20260212' GROUP BY store_code,dish_unicode,dish_name,for_qty,rel_qty;

--- 菜品粒度
SELECT
 dish_unicode,dish_name,sum(rel_qty) as "实际销量",sum(for_qty) as "预测销量",COUNT(1) as "数据条数"
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS "正向偏差"
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS "负向偏差"
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS "综合偏差"
    ,SUM(IF(a.for_qty-a.rel_qty>5 AND (a.for_qty-a.rel_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.rel_qty-a.for_qty>5 AND (a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.rel_qty-a.for_qty)>5 AND ABS(a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
 FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds = '20260212' GROUP BY dish_unicode,dish_name;


 --- 总体
 SELECT ds,
sum(rel_qty) as "实际销量",sum(for_qty) as "预测销量",COUNT(1) as "数据条数"
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS "正向偏差"
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS "负向偏差"
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS "综合偏差"
    ,SUM(IF(a.for_qty-a.rel_qty>5 AND (a.for_qty-a.rel_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.rel_qty-a.for_qty>5 AND (a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.rel_qty-a.for_qty)>5 AND ABS(a.rel_qty-a.for_qty)/a.rel_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
 FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds > '20250101' and province_name='北京' GROUP BY ds;


 --- 
 select province_name,city_name
  FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds > '20250101' GROUP BY province_name,city_name;

 --
 create table uat.hzy_sales_predict_260304 as
 SELECT
 store_code,dish_unicode,dish_name,
 a.for_qty,a.rel_qty
 FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds >'20260104' and ds<='20260303';

 ---
 SELECT COUNT(1) FROM uat.hzy_sales_predict_260304;

 ---
 SELECT
  adb_time
 FROM alg_prd.dwd_store_tk_dish_qty_log_df
 WHERE ds >= '20260308' and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -1) as STRING ),'-','')
 AND model = 'lgbv1' GROUP BY adb_time;

 ---
 SELECT
adb_time,ds
 FROM alg_prd.ads_takeaway_forecast_model_di a
 WHERE ds = '20260311' GROUP BY adb_time,ds;


 --
 SELECT adb_time
               FROM alg_prd.dwd_takeaway_forecast_model_di
              WHERE ds = '${bizdate}' GROUP BY adb_time;
---
SELECT
  min(adb_time)
 FROM alg_prd.dwd_takeaway_forecast_model_di
 WHERE ds = '20260329' 
 AND source = 'lgbm';
----
drop table uat.tk_ana_linshi_0312;
create table uat.tk_ana_linshi_0312 as
with table1 as (
 SELECT
  adb_time,store_code,dish_unicode,qty
 FROM alg_prd.dwd_store_tk_dish_qty_log_df
 WHERE ds >= '20260308' and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -1) as STRING ),'-','')
 AND model = 'lgbv1' GROUP BY adb_time,store_code,dish_unicode,qty)
 select * from table1;

---
with table1 as (
 SELECT
  a.adb_time,a.store_code,a.dish_unicode,rel_qty,for_qty,nvl(b.qty,0) as for2_qty
 FROM alg_prd.ads_takeaway_forecast_model_di a
left join uat.tk_ana_linshi_0312 b
on a.store_code = b.store_code and a.dish_unicode = b.dish_unicode
and a.adb_time = b.adb_time
 WHERE a.ds <= '20260329' and a.ds>='20260309')
 select  adb_time, SUM(ABS(rel_qty-for_qty))/SUM(rel_qty) AS "综合偏差o",SUM(ABS(rel_qty-for2_qty))/SUM(rel_qty) AS "综合偏差n",
 SUM(IF(ABS(rel_qty-for_qty)>5 AND ABS(rel_qty-for_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合caseo",
 SUM(IF(ABS(rel_qty-for2_qty)>5 AND ABS(rel_qty-for2_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合casen"
from table1 GROUP BY adb_time;

---
WITH old_set AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_unicode
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260329'
),
new_set AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_unicode
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260329'
      AND model = 'lgbv1'
)
SELECT
    (SELECT COUNT(1) FROM old_set) AS old_cnt,
    (SELECT COUNT(1) FROM new_set) AS new_cnt,
    (SELECT COUNT(1)
     FROM old_set o
     JOIN new_set n
       ON o.adb_time = n.adb_time
      AND o.store_code = n.store_code
      AND o.dish_unicode = n.dish_unicode) AS both_cnt,
    (SELECT COUNT(1)
     FROM old_set o
     LEFT JOIN new_set n
       ON o.adb_time = n.adb_time
      AND o.store_code = n.store_code
      AND o.dish_unicode = n.dish_unicode
     WHERE n.adb_time IS NULL) AS old_only_cnt,
    (SELECT COUNT(1)
     FROM new_set n
     LEFT JOIN old_set o
       ON n.adb_time = o.adb_time
      AND n.store_code = o.store_code
      AND n.dish_unicode = o.dish_unicode
     WHERE o.adb_time IS NULL) AS new_only_cnt;
--
WITH old_set AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_code,
        dish_unicode
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260329'
),
new_set AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_code,
        dish_unicode
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260329'
      AND model = 'lgbv1'
)
SELECT
    (SELECT COUNT(1) FROM old_set) AS old_cnt,
    (SELECT COUNT(1) FROM new_set) AS new_cnt,
    (SELECT COUNT(1)
     FROM old_set o
     JOIN new_set n
       ON o.adb_time = n.adb_time
      AND o.store_code = n.store_code
      AND o.dish_code = n.dish_code
      AND o.dish_unicode = n.dish_unicode) AS both_cnt,
    (SELECT COUNT(1)
     FROM old_set o
     LEFT JOIN new_set n
       ON o.adb_time = n.adb_time
      AND o.store_code = n.store_code
      AND o.dish_code = n.dish_code
      AND o.dish_unicode = n.dish_unicode
     WHERE n.adb_time IS NULL) AS old_only_cnt,
    (SELECT COUNT(1)
     FROM new_set n
     LEFT JOIN old_set o
       ON n.adb_time = o.adb_time
      AND n.store_code = o.store_code
      AND n.dish_code = o.dish_code
      AND n.dish_unicode = o.dish_unicode
     WHERE o.adb_time IS NULL) AS new_only_cnt;
---
WITH old_pred AS (
    SELECT
        adb_time,
        store_code,
        dish_unicode,
        SUM(qty) AS old_qty
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260329'
      AND source = 'lgbm'
    GROUP BY adb_time, store_code, dish_unicode
),
new_pred AS (
    SELECT
        adb_time,
        store_code,
        dish_unicode,
        SUM(qty) AS new_qty
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260329'
      AND model = 'lgbv1'
      AND adb_time = replace(cast(date_sub(TO_DATE(ds, 'YYYYMMDD'), -1) as string), '-', '')
    GROUP BY adb_time, store_code, dish_unicode
)
SELECT
    COALESCE(o.adb_time, n.adb_time) AS adb_time,
    COALESCE(o.store_code, n.store_code) AS store_code,
    COALESCE(o.dish_unicode, n.dish_unicode) AS dish_unicode,
    o.old_qty,
    n.new_qty,
    NVL(n.new_qty, 0) - NVL(o.old_qty, 0) AS diff_qty
FROM old_pred o
FULL OUTER JOIN new_pred n
  ON o.adb_time = n.adb_time
 AND o.store_code = n.store_code
 AND o.dish_unicode = n.dish_unicode
WHERE NVL(o.old_qty, 0) <> NVL(n.new_qty, 0);

---
SELECT adb_time, store_code, dish_unicode, COUNT(1) cnt
FROM alg_prd.dwd_store_tk_dish_qty_log_df
WHERE ds = '20260329'
  AND model = 'lgbv1'
  AND adb_time = replace(cast(date_sub(TO_DATE(ds, 'YYYYMMDD'), -1) as string), '-', '')
GROUP BY adb_time, store_code, dish_unicode
HAVING COUNT(1) > 1;

---
WITH old_pred AS (
    SELECT
        adb_time,
        store_code,
        dish_unicode,
        SUM(qty) AS old_qty
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260329'
      AND source = 'lgbm'
            AND adb_time = replace(cast(date_sub(TO_DATE(ds, 'YYYYMMDD'), -1) as string), '-', '')

    GROUP BY adb_time, store_code, dish_unicode
),
new_pred AS (
    SELECT
        adb_time,
        store_code,
        dish_unicode,
        SUM(qty) AS new_qty
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260329'
      AND model = 'lgbv1'
      AND adb_time = replace(cast(date_sub(TO_DATE(ds, 'YYYYMMDD'), -1) as string), '-', '')
    GROUP BY adb_time, store_code, dish_unicode
),
cmp AS (
    SELECT
        COALESCE(o.adb_time, n.adb_time) AS adb_time,
        COALESCE(o.store_code, n.store_code) AS store_code,
        COALESCE(o.dish_unicode, n.dish_unicode) AS dish_unicode,
        NVL(o.old_qty, 0) AS old_qty,
        NVL(n.new_qty, 0) AS new_qty,
        NVL(n.new_qty, 0) - NVL(o.old_qty, 0) AS diff_qty,
        ABS(NVL(n.new_qty, 0) - NVL(o.old_qty, 0)) AS abs_diff_qty
    FROM old_pred o
    FULL OUTER JOIN new_pred n
      ON o.adb_time = n.adb_time
     AND o.store_code = n.store_code
     AND o.dish_unicode = n.dish_unicode
)
SELECT
    SUM(old_qty) AS sum_old_qty,
    SUM(new_qty) AS sum_new_qty,
    SUM(diff_qty) AS sum_diff_qty,
    SUM(abs_diff_qty) AS sum_abs_diff_qty,
    SUM(abs_diff_qty) / SUM(old_qty) AS total_diff_rate
FROM cmp
WHERE old_qty > 0;

--
SELECT
  store_code,
  dish_code,
  dish_unicode,
  adb_time,
  qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_takeaway_forecast_model_di
 WHERE ds = '20260329' 
 AND source = 'lgbm';