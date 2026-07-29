--清明节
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
    'A' AS flag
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
    WHERE ds IN ('20250404','20250405','20250406')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

--每一天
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
    WHERE ds IN ('20250404','20250405','20250406')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
GROUP BY ds
;
---节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20250321','20250322','20250323','20250328','20250329','20250330')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

---2024年清明节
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
    'A' AS flag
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
    WHERE ds IN ('20240404','20240405','20240406')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

--每一天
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
    WHERE ds IN ('20240404','20240405','20240406')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
GROUP BY ds
;
---节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20240322','20240323','20240324','20240329','20240330','20240331')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

------------2025年春节 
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
    'A' AS flag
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
    WHERE ds IN ('20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

--每一天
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
    WHERE ds IN ('20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
GROUP BY ds
;
---节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20250110','20250111','20250112','20250117','20250118','20250119')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;


------------2024年春节 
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
    'A' AS flag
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
    WHERE ds IN ('20240209','20240210','20240211','20240212','20240213','20240214','20240215','20240216','20240217')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

--每一天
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
    WHERE ds IN ('20240209','20240210','20240211','20240212','20240213','20240214','20240215','20240216','20240217')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
GROUP BY ds
;
---节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20240119','20240120','20240121','20240126','20240127','20240128')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;



------------2024年国庆节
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
    'A' AS flag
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
    WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;

--每一天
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
    WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY ds,store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
GROUP BY ds
;
---节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20240830','20240831','20240901','20240906','20240907','20240908')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;


--从去年清明，到今年清明，所需要处理的节假日 节假日期间及前后两天
--按照参考历史同期的转化系数进行预测
--与线上模型预测的结果进行对比（不看人工干预后的），看下效果差异

----计算系数，节假日取去年同期节假日及前后两天相对于节前两周高峰的系数比对
--2023年清明节前两周高峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20230324','20230325','20230326','20230331','20230401','20230402')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;
--2023年清明节前一周低峰均值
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
    'A' AS flag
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
    WHERE ds IN ('20230327','20230328','20230329','20230330')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;
--2023年清明节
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
    'A' AS flag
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
    WHERE ds IN ('20230405')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;
--2023年清明节 前一天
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
    'A' AS flag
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
    WHERE ds IN ('20230404')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;
--2023年清明节 后一天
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
    'A' AS flag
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
    WHERE ds IN ('20230406')
    --WHERE ds IN ('20240608','20240609','20240610')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
    AND calc_date_t = 0
    AND model_name = 'final'
    GROUP BY store_code,data_time,calc_date_t
    ) a 
JOIN tb 
  ON a.store_code = tb.store_code
;


------------------------------------------------------------------------
-----------------------------基表---节假日日历表-------------------------
drop table alg_prd.dim_date_ya_new;
CREATE TABLE IF NOT EXISTS alg_prd.dim_date_ya_new(
	date_key STRING COMMENT '日历日期',
	 date_time STRING COMMENT '日历时间戳',
	 calendar_year STRING COMMENT '日历年',
	 is_first_half_year STRING COMMENT '是否上半年',
	 half_year_name STRING COMMENT '上半年或下半年',
	 is_leap_year STRING COMMENT '是否闰年',
	 quarter_of_year STRING COMMENT '季度',
	 quarter_name STRING COMMENT '季度名称',
	 month_of_year STRING COMMENT '月份',
	 month_of_year_name STRING COMMENT '月份名称',
	 week_of_year STRING COMMENT '一年第几周',
	 day_of_week STRING COMMENT '一周第几天',
	 day_of_week_name STRING COMMENT '星期几',
	 day_of_month STRING COMMENT '一个月第几天',
	 day_of_year STRING COMMENT '一年第几天',
	 is_last_day_of_month STRING COMMENT '是否一个月最后一天',
	 is_weekend STRING COMMENT '是否周末日',
	 is_holiday STRING COMMENT '是否节假日',
	 lunar_date STRING COMMENT '农历日期',
	 is_solar_term STRING COMMENT '是否节气日',
	 solar_term_name STRING COMMENT '节气日或非节气日',
	 is_working_day STRING COMMENT '是否工作日',
	 holiday_type STRING COMMENT '日历天类型:1：工作日；2：周末（和假期连着按假期，因节假日调休上班按工作日算; ：清明；4：五一；5：端午；6：中秋（如果和国庆连着按国庆）7：国庆；8：春节；9：春节和国庆前后两日;10:元旦',
	 other_holiday_type STRING COMMENT '日历天类型:1：平时 2：元宵节 3:情人节 4：母亲节 5：儿童节 6：父亲节 7：七夕；8：重阳；9：万圣节 10:圣诞' ,
	 is_holiday_all STRING COMMENT '是否节假日预测',
	 is_calendar_type STRING COMMENT '节假日类型',
	 is_calendar_type_name STRING COMMENT '节假日类型名称',
	 is_calendar_day STRING COMMENT '节假日第几天',
	 is_calendar_period STRING COMMENT '节假日区间',
	 calendar_peak STRING COMMENT '节前高低峰参考日(1为高峰2为低峰)' ,
	 if_x_num STRING COMMENT '节假日距前后休息日天数')
STORED AS ALIORC ;




----先出来节假日系数，然后再将去年系数转换成今年的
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
----将高低峰日期炸裂开
,rl AS (
    SELECT 
        date_key AS data_time,
        is_holiday_all,
        --is_calendar_type,
        is_calendar_type_name,
        is_calendar_day,
        is_calendar_period,
        calendar_peak,
        split_value AS is_calendar_type
    FROM alg_prd.dim_date_ya_new
    LATERAL VIEW EXPLODE(split(is_calendar_type, '\\|')) t AS split_value
)

,jc AS (
    SELECT a.store_code
        ,rl.data_time
        ,rl.is_holiday_all
        ,rl.is_calendar_type
        ,rl.is_calendar_type_name
        ,rl.is_calendar_day
        ,rl.is_calendar_period
        ,rl.calendar_peak
        ,SUM(forecast_qty) AS forecast_qty
        ,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN rl
      ON a.ds = rl.data_time
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE calc_date_t = 0
    AND model_name = 'final'
    GROUP BY a.store_code
        ,rl.data_time
        ,rl.is_holiday_all
        ,rl.is_calendar_type
        ,rl.is_calendar_type_name
        ,rl.is_calendar_day
        ,rl.is_calendar_period
        ,rl.calendar_peak
)
---节日前高低峰平均数据
,gdf AS (
        SELECT store_code 
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak
            ,AVG(forecast_qty) AS forecast_qty
            ,AVG(real_qty) AS real_qty 
        FROM (
            SELECT store_code
            ,data_time
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak
            ,forecast_qty
            ,real_qty 
            ,row_number() OVER (PARTITION BY is_calendar_type ORDER BY data_time DESC) AS rn
        FROM jc
        WHERE is_holiday_all = 0
        AND store_code = '101737'
        AND data_time < '20230203'
        AND EXISTS(
                SELECT 1
                FROM jc AS b
                WHERE jc.is_calendar_type = b.is_calendar_type
                    AND jc.store_code = b.store_code
                    AND b.is_holiday_all = 1
                    AND b.data_time = '20230203'
        )
        )
        WHERE rn <= 7
        GROUP BY store_code
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak
)
---节日当天实际数据
,jrdt AS (
    SELECT jc.store_code
          ,jc.data_time
          ,jc.is_holiday_all
          ,jc.is_calendar_type
          ,jc.is_calendar_type_name
          ,jc.is_calendar_day
          ,jc.is_calendar_period
          ,jc.calendar_peak
          ,jc.forecast_qty
          ,jc.real_qty
FROM jc
WHERE is_holiday_all = 1
  AND store_code = '101737'
  AND data_time = '20230203'
)
SELECT jrdt.store_code
      ,jrdt.data_time
      ,jrdt.is_holiday_all
      ,jrdt.is_calendar_type
      ,jrdt.is_calendar_type_name
      ,jrdt.is_calendar_day
      ,jrdt.is_calendar_period
      ,jrdt.forecast_qty
      ,jrdt.real_qty
      ,jrdt.real_qty/gf.real_qty AS gf_real_qty
      ,jrdt.real_qty/df.real_qty AS df_real_qty
FROM jrdt
JOIN gdf AS gf 
 ON jrdt.store_code = gf.store_code
AND gf.calendar_peak = 1
JOIN gdf AS df 
 ON jrdt.store_code = df.store_code
AND df.calendar_peak = 2
;

----系数回测

WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_day IN ('after_1','after_2' ) THEN df_qty ELSE gf_qty END AS x_forecast_qty
        --,gf_qty AS x_forecast_qty
        ,real_qty
        ,forecast_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds >= 20240301
    AND is_holiday_all = 1
    AND data_time = ds 
)
SELECT data_time AS "日期"
      ,is_calendar_type_name AS "节假日类型"
      ,is_calendar_type AS "节假日类型"
      ,is_calendar_period AS "节假日区间"
      ,is_calendar_day AS "节假日第几天" 
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.x_forecast_qty>a.real_qty,a.x_forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.x_forecast_qty<a.real_qty,a.real_qty-a.x_forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.x_forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.x_forecast_qty-a.real_qty>5 AND (a.x_forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.x_forecast_qty>5 AND (a.real_qty-a.x_forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.x_forecast_qty)>5 AND ABS(a.real_qty-a.x_forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM tb AS a 
GROUP BY data_time
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
;




WITH tb AS (
         SELECT  relation_id
                    ,shop
                    ,status
                    ,dish_code
                    ,dr
                    ,task_type
                    ,title
                    ,product_name
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                    ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
            FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联新品提报表主键id
            LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
            WHERE   ds = '${bizdate}'
            AND     dr = 'N' --删除标识N有效Y无效
            AND     task_type IN ('01','03','04','09','10','20','PT02','SC24')
)
select *
from tb 
WHERE  shop LIKE '南昌十店%'

WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds >= 20240301
    AND is_holiday_all = 1
    AND data_time = ds 
)
SELECT data_time AS "日期"
      ,is_calendar_type_name AS "节假日类型"
      ,is_calendar_type AS "节假日类型"
      ,is_calendar_period AS "节假日区间"
      ,is_calendar_day AS "节假日第几天" 
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.x_forecast_qty>a.real_qty,a.x_forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.x_forecast_qty<a.real_qty,a.real_qty-a.x_forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.x_forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.x_forecast_qty-a.real_qty>5 AND (a.x_forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.x_forecast_qty>5 AND (a.real_qty-a.x_forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.x_forecast_qty)>5 AND ABS(a.real_qty-a.x_forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM tb AS a 
GROUP BY data_time
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
;


---五一
WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
        ,gf_real_qty
        ,df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds = 20250429
    AND is_holiday_all = 1
    --AND data_time = ds 
)
SELECT data_time AS "日期"
      ,is_calendar_type_name AS "节假日类型"
      ,is_calendar_type AS "节假日类型"
      ,is_calendar_period AS "节假日区间"
      ,is_calendar_day AS "节假日第几天" 
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.gf_real_qty)/COUNT(1) AS gf_real_qty
    ,SUM(a.df_real_qty)/COUNT(1) AS df_real_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a 
--WHERE store_code = '121644'
GROUP BY data_time
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
;

---2024年五一
WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
        ,gf_real_qty
        ,df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds = 20240429
    AND is_holiday_all = 1
    --AND data_time = ds 
)
SELECT data_time AS "日期"
      ,is_calendar_type_name AS "节假日类型"
      ,is_calendar_type AS "节假日类型"
      ,is_calendar_period AS "节假日区间"
      ,is_calendar_day AS "节假日第几天" 
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.gf_real_qty)/COUNT(1) AS gf_real_qty
    ,SUM(a.df_real_qty)/COUNT(1) AS df_real_qty
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a 
--WHERE store_code = '121644'
GROUP BY data_time
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
;
---五一系数店明细分布
WITH tb AS (
    SELECT a.data_time
          ,a.store_code
          ,b.store_name
          ,a.is_calendar_type_name
          ,a.is_calendar_type
          ,a.is_calendar_period
          ,a.is_calendar_day
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_qty ELSE a.gf_qty END AS x_forecast_qty
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_ro ELSE a.gf_ro END AS xs
          ,a.forecast_qty
          ,a.gf_real_qty
          ,a.df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di AS a
    LEFT JOIN cmdm.dim_pub_store_basic AS b
           ON a.store_code = b.store_code
           AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE a.ds = 20250429
    AND a.is_holiday_all = 1
    --AND data_time IN ('20250501','20250502','20250503','20250504','20250505')
)
SELECT data_time
      ,store_code
      ,store_name
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
      ,IF(NVL(x_forecast_qty,0) = 0,forecast_qty,x_forecast_qty) AS x_forecast_qty
FROM tb AS a 
WHERE store_code = '116858'
;

----2024年清明节至今节假日准确率情况
WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
        ,gf_real_qty
        ,df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds >= 20240201
    AND is_holiday_all = 1
    AND data_time = ds 
)
SELECT data_time AS "日期"
      ,is_calendar_type_name AS "节假日类型"
      ,is_calendar_type AS "节假日类型"
      ,is_calendar_period AS "节假日区间"
      ,is_calendar_day AS "节假日第几天" 
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.gf_real_qty)/COUNT(1) AS gf_real_qty
    ,SUM(a.df_real_qty)/COUNT(1) AS df_real_qty
    ,SUM(ABS(a.real_qty-a.x_forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a 
--WHERE store_code = '121644'
WHERE a.x_forecast_qty > 0
  AND data_time IN ('20240402','20240403','20240404','20240405','20240406','20240407','20240408','20240429',
                    '20240430','20240501','20240502','20240503','20240504','20240505','20240506','20240507','20240512',
                    '20240606','20240607','20240608','20240609','20240610','20240611','20240612','20240616','20240810',
                    '20240913','20240914','20240915','20240916','20240917','20240918','20240919','20240929','20240930',
                    '20241001','20241002','20241003','20241004','20241005','20241006','20241007','20241008','20241009',
                    '20241225','20241229','20241230','20241231','20250101','20250102','20250103','20250125','20250126',
                    '20250127','20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204',
                    '20250205','20250206','20250212','20250214','20250308','20250402','20250403','20250404','20250405',
                    '20250406','20250407','20250408')
GROUP BY data_time
      ,is_calendar_type_name
      ,is_calendar_type
      ,is_calendar_period
      ,is_calendar_day
;
----2024年清明节至今各节假日准确率情况
WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
        ,gf_real_qty
        ,df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds >= 20240201
    AND is_holiday_all = 1
    AND data_time = ds 
)
SELECT is_calendar_type
      --预测
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.gf_real_qty)/COUNT(1) AS gf_real_qty
    ,SUM(a.df_real_qty)/COUNT(1) AS df_real_qty
    ,SUM(ABS(a.real_qty-a.x_forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a 
--WHERE store_code = '121644'
WHERE a.x_forecast_qty > 0
  AND data_time IN ('20241229','20241230','20241231','20250101','20250102','20250103')
  AND data_time IN ('20240402','20240403','20240404','20240405','20240406','20240407','20240408','20240429',
                    '20240430','20240501','20240502','20240503','20240504','20240505','20240506','20240507','20240512',
                    '20240606','20240607','20240608','20240609','20240610','20240611','20240612','20240616','20240810',
                    '20240913','20240914','20240915','20240916','20240917','20240918','20240919','20240929','20240930',
                    '20241001','20241002','20241003','20241004','20241005','20241006','20241007','20241008','20241009',
                    '20241225','20241229','20241230','20241231','20250101','20250102','20250103','20250125','20250126',
                    '20250127','20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204',
                    '20250205','20250206','20250212','20250214','20250308','20250402','20250403','20250404','20250405',
                    '20250406','20250407','20250408')
  AND data_time NOT IN ('20240606','20240607','20240608','20240609','20240610','20240611','20240612')
GROUP BY is_calendar_type
;

--2024年清明节至今合计偏差情况
WITH tb AS (
    SELECT data_time
        ,store_code
        ,is_calendar_type_name
        ,is_calendar_type
        ,is_calendar_period
        ,is_calendar_day
        ,CASE WHEN is_calendar_period = '节后' THEN df_qty ELSE gf_qty END AS x_forecast_qty
        ,real_qty
        ,forecast_qty
        ,gf_real_qty
        ,df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di
    WHERE ds >= 20240201
    AND is_holiday_all = 1
    AND data_time = ds 
)
SELECT 
    SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --系数预测
    ,SUM(a.x_forecast_qty)/COUNT(1) AS x_forecast_qty
    ,SUM(a.gf_real_qty)/COUNT(1) AS gf_real_qty
    ,SUM(a.df_real_qty)/COUNT(1) AS df_real_qty
    ,SUM(ABS(a.real_qty-a.x_forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(a.real_qty)/COUNT(1) AS real_qty
FROM tb AS a 
--WHERE store_code = '121644'
WHERE a.x_forecast_qty > 0
  AND data_time IN ('20240402','20240403','20240404','20240405','20240406','20240407','20240408','20240429',
                    '20240430','20240501','20240502','20240503','20240504','20240505','20240506','20240507','20240512',
                    '20240606','20240607','20240608','20240609','20240610','20240611','20240612','20240616','20240810',
                    '20240913','20240914','20240915','20240916','20240917','20240918','20240919','20240929','20240930',
                    '20241001','20241002','20241003','20241004','20241005','20241006','20241007','20241008','20241009',
                    '20241225','20241229','20241230','20241231','20250101','20250102','20250103','20250125','20250126',
                    '20250127','20250128','20250129','20250130','20250131','20250201','20250202','20250203','20250204',
                    '20250205','20250206','20250212','20250214','20250308','20250402','20250403','20250404','20250405',
                    '20250406','20250407','20250408')
  AND data_time NOT IN ('20240606','20240607','20240608','20240609','20240610','20240611','20240612')

;


----------------计算将相似节前/节后日期配置到该日期，以修复连休或剔除连休带来的影响---------------------------

SELECT *
FROM alg_prd.dim_date_ya_new
;
