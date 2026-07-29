--odps sql 
--********************************************************************--
--创建时间:2025-01-02 12:16:54
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx
),
tb AS (
SELECT store_code,
       dish_type_children_code,
       SUM(sale_quantity) / COUNT(1) / 7 AS qty
  FROM alg_prd.dwd_itm_dish_level_ABC_wi
 WHERE ws = '${last_sun}'
   AND is_abc = 'B'
 GROUP BY store_code, dish_type_children_code
),
details AS
 (SELECT t.*,
         ROW_NUMBER() OVER(PARTITION BY t.store_code, t.dish_unicode ORDER BY t.ds) AS rn
    FROM (SELECT a.store_code,
                 a.area_city_id AS city_id,
                 a.dish_unicode,
                 c.category_id AS dish_type_children_code,
                 c.category_name AS dish_type_children_name,
                 a.ds,
                 d.day_of_week AS weekday,
                 CASE
                   WHEN d.is_working_day = 1 THEN
                    '工作日'
                   WHEN d.is_working_day = 0 AND d.is_holiday = 0 THEN
                    '周末'
                   ELSE
                    '周末'
                 END AS day_type,
                 a.sale_quantity,
                 COUNT(1) OVER(PARTITION BY a.store_code, a.dish_unicode) AS sale_days
            FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di a
            LEFT JOIN cmdm.dim_itm_dish b
              ON b.ds = a.ds
             AND b.store_code = a.store_code
             AND b.dish_unicode = a.dish_unicode
             AND b.is_delete = 'N'
             AND b.is_sale = 'Y'
            LEFT JOIN alg_prd.dwd_dish_basck_classify_df c
              ON c.ds = '${bizdate}'
             AND b.store_code = c.store_code
             AND b.dish_code = c.dish_code
            LEFT JOIN cmdm.dim_date_ya d
              ON TO_CHAR(d.date_time, 'yyyymmdd') = a.ds
           WHERE a.ds >=
                 TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 34),
                         'yyyymmdd')
             AND a.ds <= '${bizdate}') t
   WHERE t.sale_days < 35),
hist_sales AS
 (SELECT a.store_code,
         a.dish_unicode,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
   WHERE a.ds >=
         TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 14), 'yyyymmdd')
   GROUP BY a.store_code, a.dish_unicode, a.day_type),
store_dish_type_sales AS
 (SELECT a.store_code,
         a.dish_type_children_code,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
   WHERE a.rn <= 14
   GROUP BY a.store_code, a.dish_type_children_code, a.day_type),
city_dish_type_sales AS
 (SELECT a.city_id,
         a.dish_type_children_code,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
   WHERE a.rn <= 14
   GROUP BY a.city_id, a.dish_type_children_code, a.day_type),
--回抽新品列表
hc AS (
SELECT a.store_code,
       a.dish_code,
       a.dish_unicode,
       a.re_dish_unicode,
       a.dish_type_children_code,
       a.qty_a,
       a.qty_b,
       a.qty_c,
       a.standard_name,
       a.yy_abc,
       a.abs_buffer,
       a.area_city_id,
       DECODE(a.yy_abc, 'A', a.qty_a, 'B', a.qty_b, 'C', a.qty_c) *
       NVL(a.abs_buffer, 1) AS abc_qty,
       '1' AS flog
  FROM alg_prd.src_feishu_dwd_dish_new_df a
 WHERE a.ds = '${bizdate}'
),
----1---历史有过销量的新品数据---------------------
--------历史18个月新品销量数据-店维度--------------
qty_18_st_old AS (
SELECT hc.store_code,
       a.adb_time,
       WEEKDAY(TO_DATE(a.adb_time, 'yyyymmdd')) AS wk,
       hc.dish_code,
       hc.dish_unicode,
       hc.area_city_id,
       hc.dish_type_children_code,
       a.real_qty
  FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
  JOIN hc
    ON a.store_code = hc.store_code
   AND a.dish_unicode = hc.dish_unicode
 WHERE a.ds >= '${bizdate_540}'
   AND real_qty > 0
   AND model = 'final'
),
qty_18_st AS (
SELECT store_code,
       dish_type_children_code,
       dish_code,
       dish_unicode,
       SUM(real_qty) / COUNT(1) AS qty_wk,
       1 AS fl
  FROM qty_18_st_old
 GROUP BY store_code, dish_code, dish_unicode, dish_type_children_code
),
-------历史18个月新品销量数据 城市维度
qty_18_ct_old AS (
SELECT a.store_code,
       a.adb_time,
       WEEKDAY(TO_DATE(a.adb_time, 'yyyymmdd')) AS wk,
       a.dish_code,
       a.dish_unicode,
       b.area_city_id,
       a.real_qty
  FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
  JOIN cmdm.dim_pub_store_basic AS b
    ON a.store_code = b.store_code
   AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
 WHERE a.ds >= '${bizdate_540}'
   AND a.ds <= '${bizdate_14}'
   AND model = 'final'
   AND EXISTS (SELECT 1
          FROM hc
         WHERE a.dish_unicode = hc.dish_unicode
           AND b.area_city_id = hc.area_city_id)
   AND real_qty > 0
),
qty_18_ct_new AS (
SELECT area_city_id, dish_unicode, SUM(real_qty) / COUNT(1) AS qty_wk
  FROM qty_18_ct_old
 GROUP BY area_city_id, dish_unicode
),
qty_18_ct AS (
SELECT hc.store_code,
       hc.dish_type_children_code,
       hc.dish_code,
       hc.dish_unicode,
       qty_wk,
       2 fl
  FROM hc
  JOIN qty_18_ct_new AS b
    ON hc.area_city_id = b.area_city_id
   AND hc.dish_unicode = b.dish_unicode
),
ls_hb AS (
SELECT store_code,
       dish_type_children_code,
       dish_code,
       dish_unicode,
       qty_wk,
       fl,
       row_number() OVER(PARTITION BY store_code, dish_unicode ORDER BY fl ASC) AS rn
  FROM (SELECT store_code,
               dish_type_children_code,
               dish_code,
               dish_unicode,
               qty_wk,
               fl
          FROM qty_18_st
        UNION
        SELECT store_code,
               dish_type_children_code,
               dish_code,
               dish_unicode,
               qty_wk,
               fl
          FROM qty_18_ct)
),
history_rew AS (
SELECT store_code,
       dish_type_children_code,
       dish_code,
       dish_unicode,
       qty_wk,
       fl
  FROM ls_hb
 WHERE rn = 1
),
------------------------------------
-------2-------------纯新品--------------------
--替换物料
th_dish AS (
SELECT a.store_code,
       hc.dish_code,
       hc.dish_type_children_code,
       hc.dish_unicode,
       a.dish_unicode AS re_dish_unicode,
       a.forecast_qty,
       a.ds,
       '新品预测' AS calc_log,
       'dish_new_v2' AS version,
       2 AS desc_l
  FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
 INNER JOIN hc
    ON a.store_code = hc.store_code
   AND a.dish_unicode = hc.re_dish_unicode
 WHERE a.ds > '${bizdate}'
   AND a.model = 'final'
),
--昨日销量
zr_qty AS (
SELECT store_code, dish_unicode, sale_quantity, ds
  FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di --原始13类菜品
 WHERE ds = '${bizdate}'
UNION
SELECT store_code, 'pg_' || dish_unicode, SUM(real_qty) AS real_qty, ds
  FROM alg_prd.ods_forecast_dish_package_new_di --活动套餐预测全部菜品
 WHERE ds = '${bizdate}'
   AND type = 'details'
 GROUP BY store_code, dish_unicode, ds
UNION
SELECT store_code, dish_unicode, sale_quantity, ds
  FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di --兜底全部菜品
 WHERE ds = '${bizdate}'
),
--新品昨日销量
zr_qty_new AS (
SELECT a.store_code,
       a.dish_unicode,
       a.sale_quantity,
       a.ds,
       WEEKDAY(TO_DATE(a.ds, 'yyyymmdd')) AS wk
  FROM zr_qty AS a
  JOIN hc
    ON a.store_code = hc.store_code
   AND a.dish_unicode = hc.dish_unicode
),
----------------------------------------------------------------------------
----运营替换ABC品
new_1 AS (
SELECT a.store_code,
       a.dish_code,
       a.dish_unicode,
       a.dish_type_children_code,
       CASE
         WHEN b.mean_sales IS NULL THEN
          c.mean_sales
         ELSE
          b.mean_sales * 0.6 + c.mean_sales * 0.4
       END AS qty,
       '新品预测' AS calc_log,
       'dish_new_v2' AS version,
       '1' AS flog,
       CASE
         WHEN b.mean_sales IS NULL THEN
          2
         ELSE
          1
       END AS fl
  FROM alg_prd.dwd_dish_new_df a
  LEFT JOIN hc
    ON a.store_code = hc.store_code
   AND a.dish_unicode = hc.dish_unicode
  JOIN tb
    ON a.store_code = tb.store_code
   AND a.dish_type_children_code = tb.dish_type_children_code
  LEFT JOIN hist_sales b
    ON b.store_code = a.store_code
   AND b.dish_unicode = a.dish_unicode
  LEFT JOIN store_dish_type_sales c
    ON c.store_code = a.store_code
   AND c.dish_type_children_code = a.dish_type_children_code
  LEFT JOIN city_dish_type_sales d
    ON d.city_id = hc.area_city_id
   AND d.dish_type_children_code = a.dish_type_children_code
 WHERE a.ds = '${bizdate}'
),
-----------------------------
----运营替换ABC品和历史销量平滑
abc_hist AS (
        SELECT a.store_code
              ,a.dish_code
              ,a.dish_unicode
              ,a.dish_type_children_code
              ,IF(history_rew.qty_wk > 0,((history_rew.qty_wk*4)+a.qty)/5,a.qty) AS qty
              ,a.calc_log
              ,a.version
              ,a.flog
              ,1 AS fl
        FROM new_1 AS a
        JOIN history_rew
               ON a.store_code = history_rew.store_code
              AND a.dish_unicode = history_rew.dish_unicode
)
,hist_yh AS (
        SELECT store_code
            ,dish_code
            ,dish_unicode
            ,dish_type_children_code
            ,qty
            ,calc_log || nvl(fl,'无') || '(1为历史有销量，2为纯新品)' AS calc_log
            ,version
            ,flog
            ,fl
        FROM (SELECT store_code
                    ,dish_code
                    ,dish_unicode
                    ,dish_type_children_code
                    ,qty
                    ,calc_log
                    ,version
                    ,flog
                    ,fl
                    ,row_number() OVER (PARTITION BY store_code, dish_unicode ORDER BY fl ASC) AS rn
                FROM (SELECT store_code
                            ,dish_code
                            ,dish_unicode
                            ,dish_type_children_code
                            ,qty
                            ,calc_log
                            ,version
                            ,flog
                            ,fl
                        FROM abc_hist
                        UNION ALL
                        SELECT store_code
                            ,dish_code
                            ,dish_unicode
                            ,dish_type_children_code
                            ,qty
                            ,calc_log
                            ,version
                            ,flog
                            ,fl
                        FROM new_1)
                )
            WHERE rn = 1
)
----2.有昨日销量平滑
,new_2 AS (
        SELECT a.store_code
              ,a.dish_code
              ,a.dish_unicode
              ,IF(zr_qty_new.sale_quantity > 0,((zr_qty_new.sale_quantity*4)+a.qty)/5,a.qty) AS qty
              ,a.calc_log
              ,a.version
              ,a.flog
              ,a.dish_type_children_code
              ,zr_qty_new.wk
        FROM hist_yh AS a
        LEFT JOIN zr_qty_new
               ON a.store_code = zr_qty_new.store_code
              AND a.dish_unicode = zr_qty_new.dish_unicode
)
----增加未来7天预测
,new_2_7 AS (
        SELECT a.store_code
            ,a.dish_code
            ,a.dish_unicode
            ,CASE 
                WHEN a.wk IN ('0','1','2','3') AND t_date.wk IN ('0','1','2','3') THEN a.qty
                WHEN a.wk IN ('0','1','2','3') AND t_date.wk IN ('4','5','6') THEN a.qty*1.2
                WHEN a.wk IN ('4','5','6') AND t_date.wk IN ('0','1','2','3') THEN a.qty*0.7
                WHEN a.wk IN ('4','5','6') AND t_date.wk IN ('4','5','6') THEN a.qty
                WHEN a.wk IS NULL AND t_date.wk IN ('0','1','2','3') THEN a.qty*0.7
                WHEN a.wk IS NULL AND t_date.wk IN ('4','5','6') THEN a.qty*1.2
                ELSE a.qty
            END qty
            ,a.calc_log
            ,a.version
            ,t_date.forecast_date
            ,a.dish_type_children_code
            --,a.wk
            --,t_date.wk
            ,1 AS desc_l
        FROM new_2 AS a
        JOIN t_date
        ON a.flog = t_date.flog
)
----3.平滑后与替代菜品合并
,new_z AS (
        SELECT store_code
              ,dish_type_children_code
              ,dish_code
              ,dish_unicode
              ,forecast_date
              ,forecast_qty
              ,calc_log
              ,version
              ,row_number() OVER (PARTITION BY store_code, forecast_date,dish_unicode ORDER BY desc_l DESC) AS rn
              ,desc_l
        FROM (SELECT store_code
                ,dish_type_children_code
                ,dish_code
                ,dish_unicode
                ,ds AS forecast_date
                ,forecast_qty
                ,calc_log
                ,version
                ,desc_l
            FROM th_dish
            UNION 
            SELECT store_code
                ,dish_type_children_code
                ,dish_code
                ,dish_unicode
                ,forecast_date
                ,qty AS forecast_qty
                ,calc_log
                ,version
                ,desc_l
            FROM new_2_7)
) 

INSERT OVERWRITE TABLE alg_prd_dev.dwd_dish_new_final_df PARTITION(ds = '${bizdate}')
  SELECT a.store_code,
         a.dish_type_children_code,
         a.dish_code,
         a.dish_unicode,
         a.forecast_date,
         a.forecast_qty,
         IF(hc.re_dish_unicode IS NOT NULL,
            '新品预测3(1为历史有销量，2为纯新品，3为有对标品)',
            a.calc_log) AS calc_log,
         a.version
    FROM new_z AS a
    LEFT JOIN hc
      ON a.store_code = hc.store_code
     AND a.dish_unicode = hc.re_dish_unicode
    LEFT ANTI JOIN alg_prd.ods_algo_dish_new_is_regard_di c
      ON c.ds = '${bizdate}'
     AND c.is_regard = '不关注'
     AND a.dish_code = c.dish_code
    LEFT ANTI JOIN alg_prd.src_feishu_dwd_dish_new_df d
      ON d.ds = '${bizdate}'
     AND d.yxj = '不关注'
     AND d.dish_code <> '90002923'
     AND a.store_code = d.store_code
     AND a.dish_unicode = d.dish_unicode
   WHERE rn = 1;