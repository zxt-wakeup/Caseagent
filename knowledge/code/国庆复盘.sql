（一）桌数预测
5.1~5.5 五一
5.12 母亲节
5，20 520
1.不同线级城市桌数预测的情况（大盘）
2.智能开货门店所在线级城市的预测
3.智能开货城市级别预测
4.智能开货门店的




----1 2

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
    --,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    --,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    --,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    (SELECT store_code,data_time,calc_date_t,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di 
    --WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
    WHERE ds IN ('20230930','20231001','20231002','20231003','20231004','20231005','20231006')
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
  AND tb.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
GROUP BY st.area_level,tb.area_level
;



----3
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
    --WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
    WHERE ds IN ('20230930','20231001','20231002','20231003','20231004','20231005','20231006')
      --AND data_time = '20240608' --IN ('20240608','20240609','20240610')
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


----4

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
    --  ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
    SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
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
    --WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
    WHERE ds IN ('20230930','20231001','20231002','20231003','20231004','20231005','20231006')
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
  --ABS(SUM(mat_qty-material_qty*0.95)/SUM(mat_qty)) AS "物料预测准确率",
    SUM(IF(a.material_qty>a.mat_qty,a.material_qty-a.mat_qty,0))/SUM(mat_qty) AS pdr,
    SUM(IF(a.material_qty<a.mat_qty,a.mat_qty-a.material_qty,0))/SUM(mat_qty) AS ndr,
  SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) AS zql
 FROM alg_prd.ads_jxc_inventory_sales_warning_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
--WHERE a.ds IN ('20240518')
    WHERE a.ds IN ('20241001','20241002','20241003','20241004','20241005','20240930','20240929')
    --WHERE ds IN ('20240902','20240903','20240904')
--WHERE a.ds IN ('20240429','20240430','20240501','20240502','20240503')
--AND a.store_name = '重庆三店'
  GROUP BY a.ds,a.store_name,
  parent_category_id,
  parent_category_name
)
SELECT parent_category_id AS "品类编码",
  parent_category_name AS "品类名称",
  avg(pdr),
  avg(ndr),
  avg(zql)
FROM aaa 
group by parent_category_id,
  parent_category_name
 ;
 
 

--给品类物料数量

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
 SELECT parent_category_name,COUNT(DISTINCT material_code)
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
    WHERE ds IN ('20241001','20241002','20241003','20241004','20241005','20240930','20240929')
    --WHERE ds IN ('20240902','20240903','20240904')
 GROUP BY parent_category_name
 ;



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
  FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN tb 
  ON tb.store_code = a.store_code
WHERE model = 'final' 
  AND ds IN ('20241001','20241002','20241003','20241004','20241005','20241006','20241007')
  GROUP BY store_name
  ;