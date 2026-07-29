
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
        day_of_week,
        if_x_num,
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
        ,rl.day_of_week
        ,rl.if_x_num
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
        ,rl.day_of_week
        ,rl.if_x_num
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
            ,row_number() OVER (PARTITION BY store_code,is_calendar_type ORDER BY data_time DESC) AS rn
        FROM jc
        WHERE is_holiday_all = 0
        --AND store_code = '101737'
        AND data_time < '${bizdate}'
        AND EXISTS(
                SELECT 1
                FROM jc AS b
                WHERE jc.is_calendar_type = b.is_calendar_type
                    AND jc.store_code = b.store_code
                    AND b.is_holiday_all = 1
                    AND b.data_time = '${bizdate}'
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
SELECT * from gdf;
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
          ,day_of_week
          ,if_x_num
          ,jc.forecast_qty
          ,jc.real_qty
FROM jc
WHERE is_holiday_all = 1
  --AND store_code = '101737'
  AND data_time = '${bizdate}'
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
      ,'' AS if_x_num_old
      ,if_x_num AS if_x_num_new
      ,'' AS day_of_week_old
      ,day_of_week AS day_of_week_new
FROM jrdt
JOIN gdf AS gf 
 ON jrdt.store_code = gf.store_code
AND gf.calendar_peak = 1
JOIN gdf AS df 
 ON jrdt.store_code = df.store_code
AND df.calendar_peak = 2
;

---
SELECT
  store_code,
  data_time,
  is_holiday_all,
  is_calendar_type,
  is_calendar_type_name,
  is_calendar_day,
  is_calendar_period,
  forecast_qty,
  real_qty,
  gf_real_qty,
  df_real_qty,
  if_x_num_old,
  if_x_num_new,
  day_of_week_old,
  day_of_week_new,
  ds
 FROM alg_prd.dws_forecast_table_holiday_di
 WHERE ds = '20250506';

 ----
 SELECT * from 
 alg_prd.dws_forecast_table_holiday_today_di where ds = '20250506';

 ---
 SELECT * from alg_prd.dim_date_ya_new;


 ---
 select * FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = 20250507 and material_code='4050985' and shop_name='新昌一店';


----
SELECT status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df where ds=2025051411 GROUP BY status;


----
