SELECT
    ds
    ,SUM(a.for_qty)/COUNT(1) AS for_qty
    ,SUM(a.rel_qty)/COUNT(1) AS rel_qty
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS pdr
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS ndr
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS ddr
FROM alg_prd.ads_takeaway_forecast_model_di AS a
WHERE ds >= 20250601
  AND rel_qty > 0
GROUP BY ds
;

SELECT
    ds
    ,SUM(a.for_qty*1.2)/COUNT(1) AS for_qty
    ,SUM(a.rel_qty)/COUNT(1) AS rel_qty
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS pdr
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS ndr
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS ddr
FROM alg_prd.ads_takeaway_forecast_model_di AS a
WHERE ds >= 20250601
  AND rel_qty > 0
GROUP BY ds
;

WITH tb AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  IF(for_qty<=0,0.1,for_qty) AS for_qty,
  adb_time,
  ds
    FROM alg_prd.ads_takeaway_forecast_model_di AS a 
    WHERE ds >= 20250601
    AND rel_qty > 0
)
,tb1 AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  for_qty,
  adb_time,
  IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0)/rel_qty AS pdr,
  IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0)/rel_qty AS ndr,
  TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS ds,
  ds AS ds_old
    FROM tb AS a 
)
,tb2 AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  for_qty,
  adb_time,
  IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0)/rel_qty AS pdr,
  IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0)/rel_qty AS ndr,
  TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds,
  ds AS ds_old
    FROM tb AS a 
)
,tba AS (
    SELECT tb.store_code,
            tb.store_name,
            tb.province_name,
            tb.city_name,
            tb.dish_code,
            tb.dish_type,
            tb.dish_unicode,
            tb.dish_name,
            tb.rel_qty,
            --CASE 
            --WHEN  tb.ds = '20250829' THEN tb.for_qty*2--(1 - IF((tb1.pdr + tb2.pdr)/2>0.5,0.5,tb1.pdr))
            --WHEN  tb1.pdr > 0.1 AND (tb2.pdr > 0.1 OR tb2.pdr IS NULL) THEN tb.for_qty*0.8--(1 - IF((tb1.pdr + tb2.pdr)/2>0.5,0.5,tb1.pdr))
            --WHEN  tb1.ndr > 0.5 AND (tb2.ndr > 0.5 OR tb2.pdr IS NULL) THEN tb.for_qty*2--(1 + IF((tb1.pdr + tb2.pdr)/2>2,2,tb1.pdr))
            --WHEN  tb1.ndr > 0.3 AND (tb2.ndr > 0.3 OR tb2.pdr IS NULL) THEN tb.for_qty*1.5--(1 + IF((tb1.pdr + tb2.pdr)/2>2,2,tb1.pdr))
            --WHEN  tb1.ndr > 0.1 AND (tb2.ndr > 0.1 OR tb2.pdr IS NULL) THEN tb.for_qty*1.3--(1 + IF((tb1.pdr + tb2.pdr)/2>2,2,tb1.pdr))
            --ELSE tb.for_qty*1.3
            --END AS for_qty,
            tb.for_qty,
            tb.adb_time,
            tb.ds
        FROM tb
        LEFT JOIN tb1
            ON tb.ds = tb1.ds
            AND tb.store_code = tb1.store_code
            AND tb.dish_unicode = tb1.dish_unicode
        LEFT JOIN tb2
            ON tb.ds = tb2.ds
            AND tb.store_code = tb2.store_code
            AND tb.dish_unicode = tb2.dish_unicode
)
SELECT
    ds
    ,SUM(a.for_qty)/COUNT(1) AS for_qty
    ,SUM(a.rel_qty)/COUNT(1) AS rel_qty
    ,SUM(IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0))/SUM(rel_qty) AS pdr
    ,SUM(IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0))/SUM(rel_qty) AS ndr
    ,SUM(ABS(a.rel_qty-a.for_qty))/SUM(rel_qty) AS ddr
FROM tba AS a
GROUP BY ds 
;

SELECT WEEKDAY(TO_DATE(20250910,'yyyymmdd')) 

---查看两次同向偏差的数据量


WITH tb AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  IF(for_qty<=0,0.1,for_qty) AS for_qty,
  adb_time,
  ds
    FROM alg_prd.ads_takeaway_forecast_model_di AS a 
    WHERE ds >= 20250801
    AND rel_qty > 0
)
,tb1 AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  for_qty,
  adb_time,
  IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0)/rel_qty AS pdr,
  IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0)/rel_qty AS ndr,
  TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS ds,
  ds AS ds_old
    FROM tb AS a 
)
,tb2 AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  for_qty,
  adb_time,
  IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0)/rel_qty AS pdr,
  IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0)/rel_qty AS ndr,
  TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds,
  ds AS ds_old
    FROM tb AS a 
)
,tb3 AS (
    SELECT store_code,
  store_name,
  province_name,
  city_name,
  dish_code,
  dish_type,
  dish_unicode,
  dish_name,
  rel_qty,
  for_qty,
  adb_time,
  IF(a.for_qty>a.rel_qty,a.for_qty-a.rel_qty,0)/rel_qty AS pdr,
  IF(a.for_qty<a.rel_qty,a.rel_qty-a.for_qty,0)/rel_qty AS ndr,
  TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),3,'dd'),'yyyymmdd') AS ds,
  ds AS ds_old
    FROM tb AS a 
)
    SELECT COUNT(1),
            SUM(CASE 
            WHEN  (tb1.ndr > 0 AND (tb2.ndr > 0 OR tb2.ndr IS NULL)) OR (tb1.pdr > 0 AND (tb2.pdr > 0 OR tb2.pdr IS NULL)) THEN 1
            END) AS for_qty,
            SUM(CASE 
            WHEN  (tb1.ndr > 0 AND (tb2.ndr > 0 OR tb2.ndr IS NULL) AND (tb3.ndr > 0 OR tb3.ndr IS NULL)) OR (tb1.pdr > 0 AND (tb2.pdr > 0 OR tb2.pdr IS NULL) AND (tb3.pdr > 0 OR tb3.pdr IS NULL)) THEN 1
            END) AS for_qty
        FROM tb
        LEFT JOIN tb1
            ON tb.ds = tb1.ds
            AND tb.store_code = tb1.store_code
            AND tb.dish_unicode = tb1.dish_unicode
        LEFT JOIN tb2
            ON tb.ds = tb2.ds
            AND tb.store_code = tb2.store_code
            AND tb.dish_unicode = tb2.dish_unicode
        LEFT JOIN tb3
            ON tb.ds = tb3.ds
            AND tb.store_code = tb3.store_code
            AND tb.dish_unicode = tb3.dish_unicode
