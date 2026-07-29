---国庆
WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
select
    --a.ds AS "日期",
    COUNT(DISTINCT a.store_code) AS "门店数量"
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差率"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向偏差率"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合偏差率"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase率"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase率"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase率"
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds ='20250901'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
--JOIN tb 
--  ON tb.store_code = a.store_code
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--GROUP BY a.ds
;
---国庆 干预前
WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
select
    --a.ds AS "日期",
    COUNT(DISTINCT a.store_code) AS "门店数量"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合偏差率"
    --,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd_dev.ads_forecast_table_evaluation_all_di 
    WHERE ds ='20250901'
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
--JOIN tb 
--  ON tb.store_code = a.store_code
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--GROUP BY a.ds
;

WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
select
   --substr(a.ds,1,6) AS "月份",
    st.area_level AS "城市级别"
    ,COUNT(DISTINCT a.store_code) AS "门店数量"
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= 20250501 AND ds <= 20251015
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.area_level = st.area_level 
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY --substr(a.ds,1,6),
st.area_level,tb.area_level
;



WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
select
    substr(a.ds,1,6) AS "月份",st.area_level AS "城市级别"
    --  ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
    --,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= 20250501 AND ds <= 20251015
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.area_level = st.area_level 
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY substr(a.ds,1,6),st.area_level,tb.area_level
;



----------------------国庆回测文档-------------------------

----4
WITH tb AS (
    SELECT store_code,store_name
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
select
    ds
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008')
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY ds
;


WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
select
    st.area_level AS "城市级别"
    --  ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
    --,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    --,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008')
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level 
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY st.area_level,tb.area_level
;

---整体

WITH tb AS (
    SELECT area_level
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY area_level
)
select 
     SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    --,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008')
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level 
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
;

--按门店top100

----桌数偏差TOP100
WITH tb AS (
    SELECT store_code,store_name
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT a.ds,store_name
    ,AVG(a.forecast_qty) AS "预测桌数"
    ,AVG(a.real_qty) AS "实际桌数"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
  FROM (
      SELECT ds,store_code,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty
      FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008')
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
        GROUP BY ds,store_code
  ) AS a
JOIN tb 
  ON tb.store_code = a.store_code
  GROUP BY a.ds,store_name
  order by SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) desc
  limit 100
  ;


 
---品类预测 这里需要根据实际日期 -2 

WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,aaa AS (
 SELECT a.ds,a.store_name,parent_category_id,
  parent_category_name,
  --ABS(SUM(mat_qty-material_qty)/SUM(mat_qty)) AS "物料预测准确率",
    SUM(IF(a.material_qty>a.mat_qty,a.material_qty-a.mat_qty,0))/SUM(mat_qty) AS pdr,
    SUM(IF(a.material_qty<a.mat_qty,a.mat_qty-a.material_qty,0))/SUM(mat_qty) AS ndr,
  SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) AS zql

    ,SUM(IF(a.material_qty-a.mat_qty>5 AND (a.material_qty-a.mat_qty)/a.mat_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.mat_qty-a.material_qty>5 AND (a.mat_qty-a.material_qty)/a.mat_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.mat_qty-a.material_qty)>5 AND ABS(a.mat_qty-a.material_qty)/a.mat_qty>0.2,1,0))/COUNT(1) AS c
 FROM alg_prd.ads_jxc_inventory_sales_warning_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
--WHERE a.ds IN ('20240518')
    WHERE a.ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20250929','20250930')
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
 AND ABS(mat_qty-material_qty)/mat_qty < 10
  GROUP BY a.ds,a.store_name,
  parent_category_id,
  parent_category_name
)
SELECT 
    --ds,
    parent_category_id AS "品类编码",
  parent_category_name AS "品类名称",
  avg(pdr),
  avg(ndr),
  avg(zql),
  avg(a),
  avg(b),
  avg(c)
FROM aaa 
group by 
    --ds,
    parent_category_id,
  parent_category_name
 ;

 
--品类偏差门店排名
WITH tb AS (
    SELECT store_code,store_name
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT
 st.store_name AS 门店名称,
  parent_category_name AS 品类名称,
  --a.material_code AS 物料编码,
 -- material_name AS 物料名称,
    AVG(a.material_qty) AS "预测物料",
    AVG(a.mat_qty) AS "实际物料",
    SUM(IF(a.material_qty>a.mat_qty,a.material_qty-a.mat_qty,0))/SUM(mat_qty) AS pdr,
    SUM(IF(a.material_qty<a.mat_qty,a.mat_qty-a.material_qty,0))/SUM(mat_qty) AS ndr,
  SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) AS zql
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.store_code = a.store_code
 --AND st.manager_region_name = '陈骁'
    WHERE a.ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20250929','20250930')
 group by st.store_name,
        parent_category_name
        --a.material_code,
        --material_name
  ORDER BY SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) DESC
  ;

----分城市 
WITH tb AS (
    SELECT city_name
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
        GROUP BY city_name
)
select
    st.city_name AS "城市"
    --  ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
    --,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
    --,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    --,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    --,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    --WHERE ds IN ('20240608','20240609','20240610')
    --WHERE ds IN ('20250501','20250502','20250503','20250504','20250505')
    WHERE ds IN ('20251001','20251002','20251003','20251004','20251005','20251006','20251007','20251008')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 1
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.city_name = st.city_name 
  --AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY st.city_name,tb.city_name
;


------------------------菜品预测------------------------

WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT category_name AS "菜品分类"
      ,COUNT(DISTINCT dish_unicode) AS "菜品数量"
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合偏差率"
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
    JOIN alg_prd_dev.dwd_dish_basck_classify_df AS b
      ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    AND b.ds = MAX_PT('alg_prd_dev.dwd_dish_basck_classify_df')
    JOIN tb AS c
      ON a.store_code = c.store_code
    WHERE a.ds >= '20250501'
    AND a.ds <= '20251015'
    AND model = 'final'
GROUP BY category_name
;


WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,fw AS (
    SELECT SUBSTR(a.ds,1,6) AS "月份",
a.store_code,
      COUNT(DISTINCT dish_unicode) AS "菜品数量"
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合偏差率"
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
    --JOIN alg_prd.dwd_dish_basck_classify_df AS b
    --  ON a.dish_code = b.dish_code
    --AND a.store_code = b.store_code
    --AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
    JOIN tb AS c
      ON a.store_code = c.store_code
    WHERE a.ds >= '20250501'
    AND a.ds <= '20251015'
    AND model = 'final'
GROUP BY a.store_code
        ,SUBSTR(a.ds,1,6)
)
SELECT --月份
      --,AVG(综合偏差率)
      COUNT(1),
        sum(IF(综合偏差率<=0.2,1,0)) AS "偏差率_20"
      ,sum(IF(综合偏差率<=0.25 AND 综合偏差率>0.2,1,0)) AS "偏差率_25"
      ,sum(IF(综合偏差率<=0.3 AND 综合偏差率>0.25,1,0)) AS "偏差率_30"
      ,sum(IF(综合偏差率<=0.35 AND 综合偏差率>0.3,1,0)) AS "偏差率_35"
      ,sum(IF(综合偏差率<=0.4 AND 综合偏差率>0.35,1,0)) AS "偏差率_40"
      ,sum(IF(综合偏差率<=0.45 AND 综合偏差率>0.4,1,0)) AS "偏差率_45"
      ,sum(IF(综合偏差率<=0.5 AND 综合偏差率>0.45,1,0)) AS "偏差率_50"
      ,sum(IF(综合偏差率<=0.55 AND 综合偏差率>0.5,1,0)) AS "偏差率_55"
      ,sum(IF(综合偏差率<=0.6 AND 综合偏差率>0.55,1,0)) AS "偏差率_60"
      ,sum(IF(综合偏差率<=0.65 AND 综合偏差率>0.6,1,0)) AS "偏差率_65"
      ,sum(IF(综合偏差率>0.65,1,0)) AS "偏差率_65+"
      --percentile_approx(综合偏差率, 0.05)
      --,percentile_approx(综合偏差率, 0.1)
      --,percentile_approx(综合偏差率, 0.2)
      --,percentile_approx(综合偏差率, 0.3)
      --,percentile_approx(综合偏差率, 0.4)
      --,percentile_approx(综合偏差率, 0.5)
      --,percentile_approx(综合偏差率, 0.6)
      --,percentile_approx(综合偏差率, 0.7)
      --,percentile_approx(综合偏差率, 0.8)
      --,percentile_approx(综合偏差率, 0.9)
      --,percentile_approx(综合偏差率, 0.95)
FROM fw
--group by 月份
;


SELECT SUM(ABS(a.real_qty-a.forecast_qty)),
SUM(a.real_qty)-SUM(a.forecast_qty)
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
    JOIN alg_prd.dwd_dish_basck_classify_df AS b
      ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
    WHERE a.ds >= '20250501'
    AND a.ds <= '20251015'
    AND model = 'final'
GROUP BY a.store_code--SUBSTR(a.ds,1,6)