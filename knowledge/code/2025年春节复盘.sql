时间范围：1.26~2.11 
春运开始；1.14~1.19  
春节前一周；1.20~1.27 
除夕、初一：1.28~1.29 
春节期间；1.30~2.4
春节后一周：2.5~2.11

---干预之前

drop table uat.u20252020;
create table uat.u20252020 AS 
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
SELECT a.*
FROM alg_prd.dws_chain_scm_material_wlj_dwl_df AS a
JOIN tb 
  ON a.shop_name = tb.store_name
WHERE ds = '${bizdate}'
;




----整体 干预之前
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
select SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT a.ds,a.store_code,IF(b.fcst_table_num IS NOT NULL,fcst_table_num,a.forecast_qty) AS forecast_qty,a.real_qty 
        FROM (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= 20250114
            AND ds <= 20250211
            --WHERE ds IN ('20240902','20240903','20240904')
            --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
            AND calc_date_t = 0
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) AS a
        LEFT JOIN (
                SELECT b.fcst_ds,b.store_code,fcst_table_num
            FROM alg_prd.ads_sales_fcst_store_table_dly_df AS b
            WHERE ds >= 20250112
            AND fcst_ds = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
            ) AS b
        ON a.store_code = b.store_code
        AND a.ds = b.fcst_ds
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

----整体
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
select SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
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
    WHERE ds >= 20250114
      AND ds <= 20250211
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;
----整体 去年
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
select SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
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
    WHERE ds >= 20240126
      AND ds <= 20240225
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

---全国门店

----整体 全国门店
select SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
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
    WHERE ds >= 20250114
      AND ds <= 20250211
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
;
----整体 去年 全国门店
select SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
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
    WHERE ds >= 20240126
      AND ds <= 20240225
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
;

----整体按天 干预前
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
    (SELECT a.ds,a.store_code,IF(b.fcst_table_num IS NOT NULL,fcst_table_num,a.forecast_qty) AS forecast_qty,a.real_qty 
        FROM (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_all_di 
            WHERE ds >= 20250114
            AND ds <= 20250211
            --WHERE ds IN ('20240902','20240903','20240904')
            --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
            AND calc_date_t = 0
            AND model_name = 'final'
            GROUP BY ds,store_code,data_time,calc_date_t
            ) AS a
        LEFT JOIN (
                SELECT b.fcst_ds,b.store_code,fcst_table_num
            FROM alg_prd.ads_sales_fcst_store_table_dly_df AS b
            WHERE ds >= 20250112
            AND fcst_ds = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
            ) AS b
        ON a.store_code = b.store_code
        AND a.ds = b.fcst_ds
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY ds
;
----整体按天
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
    ,COUNT(DISTINCT a.store_code)
    ,AVG(a.forecast_qty) AS forecast_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT ds,store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= 20250114
      AND ds <= 20250211
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY ds
;
----整体按天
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
    ,AVG(a.forecast_qty) AS forecast_qty
FROM 
    (SELECT forecast_date AS ds,store_code,SUM(forecast_qty) AS forecast_qty 
    FROM alg_prd.dws_forecast_table_result_di
    WHERE ds = 20250208
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    --AND calc_date_t = 0
    GROUP BY forecast_date,store_code
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY ds
;



----整体按天 去年同期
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
    WHERE ds >= 20240126
      AND ds <= 20240225
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
  GROUP BY ds
;

---城市级别整体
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
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c 
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= 20250114
      AND ds <= 20250211
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level 
WHERE tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市','六线城市')
GROUP BY st.area_level,tb.area_level
;


---城市级别整体 去年同期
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
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c 
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    WHERE ds >= 20240126
      AND ds <= 20240225
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level 
WHERE tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市','六线城市')
GROUP BY st.area_level,tb.area_level
;



---城市级别 按天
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
select a.ds,
    st.area_level AS "城市级别" 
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
    WHERE ds >= 20250114
      AND ds <= 20250211
    --WHERE ds IN ('20240902','20240903','20240904')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level 
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY a.ds,st.area_level,tb.area_level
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
    WHERE ds >= 20250126
      AND ds <= 20250211
    AND calc_date_t = 0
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
 
---品类预测 这里需要根据实际日期 -2  总计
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
    WHERE a.ds >= 20250112
      AND a.ds <= 20250209
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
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

 
---品类预测 这里需要根据实际日期 -2  春运开始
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
    WHERE a.ds >= 20250112
      AND a.ds <= 20250117
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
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
 
---品类预测 这里需要根据实际日期 -2  春节前一周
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
    WHERE a.ds >= 20250118
      AND a.ds <= 20250125
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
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
---品类预测 这里需要根据实际日期 -2  春节期间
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
    WHERE a.ds >= 20250126
      AND a.ds <= 20250202
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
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
---品类预测 这里需要根据实际日期 -2  春节后一周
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
    WHERE a.ds >= 20250203
      AND a.ds <= 20250209
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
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



---品类预测分日期 这里需要根据实际日期 -2 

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
    WHERE a.ds >= 20250124
      AND a.ds <= 20250209
--AND a.store_name = '重庆三店'
  GROUP BY a.ds,a.store_name,
  parent_category_id,
  parent_category_name
)
SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds,
  avg(CASE WHEN parent_category_name = '保鲜' THEN zql ELSE NULL END) AS "保鲜", 
  avg(CASE WHEN parent_category_name = '常温' THEN zql ELSE NULL END) AS "常温", 
  avg(CASE WHEN parent_category_name = '果蔬' THEN zql ELSE NULL END) AS "果蔬", 
  avg(CASE WHEN parent_category_name = '冷冻' THEN zql ELSE NULL END) AS "冷冻", 
  avg(CASE WHEN parent_category_name = '火锅底料' THEN zql ELSE NULL END) AS "火锅底料", 
  avg(CASE WHEN parent_category_name = '酒水' THEN zql ELSE NULL END) AS "酒水"
FROM aaa 
group by 
    ds
 ;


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
SELECT store_name
    ,AVG(a.forecast_qty) AS "预测桌数"
    ,AVG(a.real_qty) AS "实际桌数"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
  FROM (
      SELECT ds,store_code,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty
      FROM alg_prd.ads_forecast_table_evaluation_di
        WHERE model = 'final' 
        AND ds >= 20250114
        AND ds <= 20250211
        GROUP BY ds,store_code
  ) AS a
JOIN tb 
  ON tb.store_code = a.store_code
  GROUP BY store_name
  order by SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty)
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
    WHERE a.ds >= 20250126
      AND a.ds <= 20250202
 group by st.store_name,
        parent_category_name
        --a.material_code,
        --material_name
  ORDER BY SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) DESC
  ;


---桌数系数
WITH tb AS (
    SELECT store_code,store_name,area_level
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
SELECT ds--,area_level
,SUM(fcst_table_num)/SUM(table_num_max) AS fcst_ratio
FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df AS a
JOIN tb 
  ON a.store_code = tb.store_code
WHERE ds >= 20250120
  AND ds <= 20250211
  AND ds NOT IN ('20250128','20250129')
  --AND a.store_code = '100668'
  AND fcst_ds = ds
GROUP BY ds--,area_level
;

--物料系数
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
--,aaa AS (
 SELECT TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
 ,a.parent_category_id,
  a.parent_category_name,
  SUM(material_qty)/SUM(sell_num_hight) AS fcst_ratio
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
JOIN alg_prd.ads_algo_material_recommend_check_df AS ck 
  ON tb.store_code = ck.store_code
 AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') = SUBSTR(ck.ds,1,8)
 AND a.material_code = ck.material_code
 AND ck.ds LIKE '%11'
WHERE a.ds >= 20250118
  AND a.ds <= 20250209
  AND a.ds NOT IN ('20250126','20250127')
--AND a.store_name = '重庆三店'
  GROUP BY a.ds,--a.store_name,
  a.parent_category_id,
  a.parent_category_name
 
--春节前一周；1.20~1.27 
--除夕、初一：1.28~1.29 
--春节期间；1.30~2.4
--春节后一周：2.5~2.11


---物料实际系数/桌数系数区间范围
--春节前一周1.20~1.27 
WITH tb AS (
    SELECT store_code,store_name,area_level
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
,zs AS (
    SELECT ds,a.store_code
    ,SUM(fcst_table_num)/SUM(table_num_max) AS fcst_ratio
    FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df AS a
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE ds >= 20250120
    AND ds <= 20250127
    AND ds NOT IN ('20250128','20250129')
    --AND a.store_code = '100668'
    AND fcst_ds = ds
    GROUP BY ds,a.store_code

)
,wl AS (
     SELECT TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds
        ,a.store_code
        ,a.material_code
        ,SUM(mat_qty)/SUM(sell_num_hight) AS fcst_ratio
        FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
        JOIN tb 
        ON tb.store_code = a.store_code
        JOIN alg_prd.ads_algo_material_recommend_check_df AS ck 
        ON tb.store_code = ck.store_code
        AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') = SUBSTR(ck.ds,1,8)
        AND a.material_code = ck.material_code
        AND ck.ds LIKE '%11'
        WHERE a.ds >= 20250118
        AND a.ds <= 20250125
        AND a.ds NOT IN ('20250126','20250127')
        AND a.parent_category_name IN ('保鲜','常温','果蔬','冷冻','火锅底料','酒水')
        --AND a.store_name = '重庆三店'
        GROUP BY a.ds
        ,a.store_code
        ,a.material_code
)
SELECT COUNT(1) AS "总数"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<=-1,1,0)) AS "低估100%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>=-1,1,0)) AS "低估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.8,1,0)) AS "低估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.6,1,0)) AS "低估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.4,1,0)) AS "低估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0   AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.2,1,0)) AS "低估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0  ,1,0)) AS "高估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.2,1,0)) AS "高估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.4,1,0)) AS "高估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.6,1,0)) AS "高估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 1   AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.8,1,0)) AS "高估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)>=1,1,0)) AS "高估100%"
FROM zs  
JOIN wl 
  ON zs.ds = wl.ds
 AND zs.store_code = wl.store_code
;
--除夕、初一：1.28~1.29 
WITH tb AS (
    SELECT store_code,store_name,area_level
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
,zs AS (
    SELECT ds,a.store_code
    ,SUM(fcst_table_num)/SUM(table_num_max) AS fcst_ratio
    FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df AS a
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE ds IN ('20250128','20250129')
    --AND a.store_code = '100668'
    AND fcst_ds = ds
    GROUP BY ds,a.store_code

)
,wl AS (
     SELECT TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds
        ,a.store_code
        ,a.material_code
        ,SUM(mat_qty)/SUM(sell_num_hight) AS fcst_ratio
        FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
        JOIN tb 
        ON tb.store_code = a.store_code
        JOIN alg_prd.ads_algo_material_recommend_check_df AS ck 
        ON tb.store_code = ck.store_code
        AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') = SUBSTR(ck.ds,1,8)
        AND a.material_code = ck.material_code
        AND ck.ds LIKE '%11'
        WHERE a.ds IN ('20250126','20250127')
        AND a.parent_category_name IN ('保鲜','常温','果蔬','冷冻','火锅底料','酒水')
        --AND a.store_name = '重庆三店'
        GROUP BY a.ds
        ,a.store_code
        ,a.material_code
)
SELECT COUNT(1) AS "总数"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<=-1,1,0)) AS "低估100%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>=-1,1,0)) AS "低估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.8,1,0)) AS "低估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.6,1,0)) AS "低估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.4,1,0)) AS "低估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0   AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.2,1,0)) AS "低估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0  ,1,0)) AS "高估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.2,1,0)) AS "高估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.4,1,0)) AS "高估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.6,1,0)) AS "高估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 1   AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.8,1,0)) AS "高估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)>=1,1,0)) AS "高估100%"
FROM zs  
JOIN wl 
  ON zs.ds = wl.ds
 AND zs.store_code = wl.store_code
;

--春节期间；1.30~2.4
WITH tb AS (
    SELECT store_code,store_name,area_level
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
,zs AS (
    SELECT ds,a.store_code
    ,SUM(fcst_table_num)/SUM(table_num_max) AS fcst_ratio
    FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df AS a
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE ds >= 20250130
    AND ds <= 20250204 
    --AND a.store_code = '100668'
    AND fcst_ds = ds
    GROUP BY ds,a.store_code

)
,wl AS (
     SELECT TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds
        ,a.store_code
        ,a.material_code
        ,SUM(mat_qty)/SUM(sell_num_hight) AS fcst_ratio
        FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
        JOIN tb 
        ON tb.store_code = a.store_code
        JOIN alg_prd.ads_algo_material_recommend_check_df AS ck 
        ON tb.store_code = ck.store_code
        AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') = SUBSTR(ck.ds,1,8)
        AND a.material_code = ck.material_code
        AND ck.ds LIKE '%11'
        WHERE a.ds >= 20250128
        AND a.ds <= 20250202 
        AND a.parent_category_name IN ('保鲜','常温','果蔬','冷冻','火锅底料','酒水')
        --AND a.store_name = '重庆三店'
        GROUP BY a.ds
        ,a.store_code
        ,a.material_code
)
SELECT COUNT(1) AS "总数"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<=-1,1,0)) AS "低估100%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>=-1,1,0)) AS "低估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.8,1,0)) AS "低估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.6,1,0)) AS "低估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.4,1,0)) AS "低估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0   AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.2,1,0)) AS "低估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0  ,1,0)) AS "高估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.2,1,0)) AS "高估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.4,1,0)) AS "高估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.6,1,0)) AS "高估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 1   AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.8,1,0)) AS "高估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)>=1,1,0)) AS "高估100%"
FROM zs  
JOIN wl 
  ON zs.ds = wl.ds
 AND zs.store_code = wl.store_code
;
--春节后一周：2.5~2.11
WITH tb AS (
    SELECT store_code,store_name,area_level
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
,zs AS (
    SELECT ds,a.store_code
    ,SUM(fcst_table_num)/SUM(table_num_max) AS fcst_ratio
    FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df AS a
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE ds >= 20250205
    AND ds <= 20250211
    --AND a.store_code = '100668'
    AND fcst_ds = ds
    GROUP BY ds,a.store_code

)
,wl AS (
     SELECT TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS ds
        ,a.store_code
        ,a.material_code
        ,SUM(mat_qty)/SUM(sell_num_hight) AS fcst_ratio
        FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
        JOIN tb 
        ON tb.store_code = a.store_code
        JOIN alg_prd.ads_algo_material_recommend_check_df AS ck 
        ON tb.store_code = ck.store_code
        AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') = SUBSTR(ck.ds,1,8)
        AND a.material_code = ck.material_code
        AND ck.ds LIKE '%11'
        WHERE a.ds >= 20250203
        AND a.ds <= 20250209
        AND a.parent_category_name IN ('保鲜','常温','果蔬','冷冻','火锅底料','酒水')
        --AND a.store_name = '重庆三店'
        GROUP BY a.ds
        ,a.store_code
        ,a.material_code
)
SELECT COUNT(1) AS "总数"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<=-1,1,0)) AS "低估100%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>=-1,1,0)) AS "低估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.8,1,0)) AS "低估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.6,1,0)) AS "低估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)<-0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.4,1,0)) AS "低估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0   AND (wl.fcst_ratio - zs.fcst_ratio)>=-0.2,1,0)) AS "低估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.2 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0  ,1,0)) AS "高估0%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.4 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.2,1,0)) AS "高估20%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.6 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.4,1,0)) AS "高估40%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 0.8 AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.6,1,0)) AS "高估60%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)< 1   AND (wl.fcst_ratio - zs.fcst_ratio)>= 0.8,1,0)) AS "高估80%"
      ,SUM(IF((wl.fcst_ratio - zs.fcst_ratio)>=1,1,0)) AS "高估100%"
FROM zs  
JOIN wl 
  ON zs.ds = wl.ds
 AND zs.store_code = wl.store_code
;