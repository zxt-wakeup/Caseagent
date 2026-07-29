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
SELECT st.area_level AS "城市级别"
      ,IF(tb.area_level IS NOT NULL,'是','否') AS "是否自动开货门店所属城市级别"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "店均偏差率"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN tb 
  ON tb.area_level = st.area_level
WHERE a.ds IN ('20240520')
--WHERE a.ds IN ('20240512')
--WHERE a.ds IN ('20240501','20240502','20240503','20240504','20240505')
  AND model = 'final'
  AND real_qty > 10
  AND st.area_level IN ('一线城市','新一线城市','二线城市','三线城市','四线城市','五线城市')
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
SELECT st.city_name AS "自动开货门店所在城市"
      ,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "店均偏差率"
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.city_name = st.city_name
WHERE a.ds IN ('20240520')
--WHERE a.ds IN ('20240512')
--WHERE a.ds IN ('20240501','20240502','20240503','20240504','20240505')
  AND model = 'final'
  AND real_qty > 10
GROUP BY st.city_name,tb.city_name
;



----4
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
SELECT a.ds,SUM(real_qty) AS "实际桌数"
      ,SUM(forecast_qty) AS "预测桌数"
      ,COUNT(DISTINCT a.store_code) AS "门店数量"
      ,ROUND(SUM(real_qty)/COUNT(DISTINCT a.store_code),2) AS "店均实际桌数"
      ,ROUND(SUM(forecast_qty)/COUNT(DISTINCT a.store_code),2) AS "店均预测桌数"
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "店均偏差率"
      
    --,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    --,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
    --,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
    --,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    --,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    --,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
      
    ,SUM(IF(a.forecast_qty*0.9>a.real_qty,a.forecast_qty*0.9-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.forecast_qty*0.9<a.real_qty,a.real_qty-a.forecast_qty*0.9,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty*0.9))/SUM(real_qty) AS ddr
    ,SUM(IF(a.forecast_qty*0.9-a.real_qty>5 AND (a.forecast_qty*0.9-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty*0.9>5 AND (a.real_qty-a.forecast_qty*0.9)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty*0.9)>5 AND ABS(a.real_qty-a.forecast_qty*0.9)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
JOIN tb 
  ON tb.store_code = st.store_code
WHERE a.ds IN ('20240520')
--WHERE a.ds IN ('20240512','20230514')
--WHERE a.ds IN ('20240501','20240502','20240503','20240504','20240505')
--WHERE a.ds IN ('20230429','20230430','20230501','20230502','20230503')
--WHERE a.ds IN ('20230514')
--WHERE a.ds IN ('20230520')
  AND model = 'final'
  --AND real_qty > 10
  group by a.ds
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
  SUM(ABS(mat_qty-material_qty*0.9))/SUM(mat_qty) AS zql
 FROM alg_prd.ads_jxc_inventory_sales_warning_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
--WHERE a.ds IN ('20240518')
WHERE a.ds IN ('20240510')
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


 --整体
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
 SELECT  SUM(IF(a.material_qty>a.mat_qty,a.material_qty-a.mat_qty,0))/SUM(mat_qty) AS pdr,
    SUM(IF(a.material_qty<a.mat_qty,a.mat_qty-a.material_qty,0))/SUM(mat_qty) AS ndr,
  SUM(ABS(mat_qty-material_qty))/SUM(mat_qty) AS "物料预测准确率",
  SUM(ABS(dish_real_qty-dish_for_qty))/SUM(dish_real_qty) AS "菜品预测准确率",
  SUM(ABS(dr_real_qty-forecast_qty))/SUM(dr_real_qty) AS "桌数预测准确率"
 FROM alg_prd.ads_jxc_inventory_sales_warning_df AS a
JOIN tb 
  ON tb.store_code = a.store_code
WHERE a.ds IN ('20240520')
--WHERE a.ds IN ('20240512')
--WHERE a.ds IN ('20240501','20240502','20240503','20240504','20240505')
 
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
 WHERE ds = 20240520
 GROUP BY parent_category_name
 ;

