--@exclude_input=alg_prd.dwd_algo_material_soup_df
--@exclude_input=udi.src_seal_stock_scm_inventory_hf
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.ads_pot_dish_month_ratio_di
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=udi.ods_supply_scm_material_unit_conversion_view_df
--odps sql 
--********************************************************************--
--创建时间:2022-12-26 11:08:15
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：菜品销量预测数据
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




WITH tb AS (
        SELECT a.store_code
            ,b.material_code
            ,a.cur_day
            ,a.weight
            ,2 AS flog
        FROM (SELECT store_code
                    ,cur_day
                    ,weight
                    ,code AS parent_category_id
                    ,'1' AS flog
                FROM alg_prd.ods_forecast_store_manual_df 
                WHERE ds = '${bizdate}'
                AND type = 'material_type') AS a
        JOIN (SELECT parent_category_id
                    ,material_code
                    ,'1' AS flog
            FROM alg_prd.ads_jxc_material_grading_df 
            WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df ')
            ) AS b
        ON a.flog = b.flog
        AND a.parent_category_id = b.parent_category_id
        UNION ALL 
        SELECT a.store_code
            ,b.material_code
            ,a.cur_day
            ,a.weight
            ,1 AS flog
        FROM (SELECT store_code
                    ,cur_day
                    ,weight
                    ,code AS material_code
                    ,'1' AS flog
                FROM alg_prd.ods_forecast_store_manual_df
                WHERE ds = '${bizdate}'
                AND type = 'material') AS a
        JOIN (SELECT parent_category_id
                    ,material_code
                    ,'1' AS flog
            FROM alg_prd.ads_jxc_material_grading_df 
            WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df ')
            ) AS b
        ON a.flog = b.flog
        AND a.material_code = b.material_code
)
,tb1 AS (
        SELECT cur_day
            ,weight
            ,store_code
            ,material_code
            ,flog
            ,row_number() OVER (PARTITION BY store_code,cur_day,material_code ORDER BY flog ASC) AS rn
        FROM tb
        WHERE cur_day >= '${bizdate}'
)
,tb2 AS (
    SELECT store_code
      ,material_code
      ,cur_day
      ,weight
    FROM tb1
    WHERE rn = 1
)
INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}')
SELECT store_code           --门店编码 
      ,material_code        --物料编码
      ,MAX(material_name) AS material_name     --物料名称
      ,material_base_unit_code AS stock_unit   --库存名称
      ,biz_date             --销售日
      ,CAST(SUM(IF(forecast_qty<=0,0.01,forecast_qty)) AS FLOAT) AS forecast_qty       --预测量
      ,MAX(forecast_version)     --版本
      ,MAX(source)               --来源
      ,MAX(calc_date)            --计算日
      ,GETDATE() AS etl_time
      ,CAST(SUM(flag) AS INT)
      --,MAX(IF(practice_all = '00',10,practice_all)) AS practice_all
FROM (SELECT a.store_code         
            ,a.material_code     
            ,a.material_name     
            ,a.stock_unit AS material_base_unit_code
            ,a.biz_date        
            --,forecast_qty 
            ,NVL(tb2.weight,1) * forecast_qty AS forecast_qty
            ,a.forecast_version 
            --,practice_all
            ,a.source           
            ,a.calc_date
            ,a.flag       
        FROM alg_prd.dwd_forecast_dish_sale_data_di AS a
        LEFT JOIN tb2
             ON a.store_code = tb2.store_code
            AND a.material_code = tb2.material_code
            AND a.biz_date = tb2.cur_day
        WHERE a.ds = '${bizdate}'
) AS a
WHERE NOT EXISTS(
            SELECT 1
        FROM alg_prd.dwd_small_start_inventory_df AS b 
        JOIN cmdm.dim_pub_store_basic AS st
          ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
         AND b.shop_id = st.pos_store_id
        WHERE b.ds = MAX_PT('alg_prd.dwd_small_start_inventory_df')
          AND a.store_code = st.store_code
          AND a.material_code = b.material_code
)
GROUP BY store_code            
      ,material_code            
      ,material_base_unit_code
      ,biz_date             
;

----小料台物料造数据

WITH tb AS (
    SELECT replace(SUBSTR(use_date,1,10),'-','') AS use_date
      ,date_attribute
      ,1 AS fl
FROM alg_prd.ads_alg_ieos_marketing_calendar_df
WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
  AND replace(SUBSTR(use_date,1,10),'-','') >= '${today}'
  AND replace(SUBSTR(use_date,1,10),'-','') <= '${today_7}'
)
,tb2 AS (
    SELECT
  st.store_code,
  a.material_code,
  material_unit_code,
  re_low_table2,
  re_top_table2,
  1 AS fl
FROM alg_prd.dwd_small_start_inventory_df AS a 
JOIN cmdm.dim_pub_store_basic AS st  
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.ds = MAX_PT('alg_prd.dwd_small_start_inventory_df')
)
INSERT INTO alg_prd.ads_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}')
SELECT
  a.store_code,
  a.material_code,
  '' AS material_name,
  material_unit_code AS stock_unit,
  b.use_date AS biz_date,
  CAST(NVL(IF(IF(b.date_attribute = 1,a.re_top_table2,a.re_low_table2)<=0,0.01
    ,IF(b.date_attribute = 1,a.re_top_table2,a.re_low_table2)),0.01) AS FLOAT ) AS forecast_qty,
  'sm' AS forecast_version,
  'sm' AS source,
  '${today}' AS calc_date,
  GETDATE() AS etl_time,
  222 AS flag
FROM tb2 AS a 
JOIN tb AS b
  ON a.fl = b.fl
;



INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_sale_data_di PARTITION (ds,type)
SELECT
  store_code,
  material_code,
  material_name,
  stock_unit,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  '${bizdatehh}' AS ds,
  type
 FROM alg_prd.dwd_forecast_dish_sale_data_di
 WHERE ds = '${bizdate}'
;