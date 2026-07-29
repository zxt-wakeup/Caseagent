--@exclude_input=udi.ods_ikms_dish_standard_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.ods_forecast_dish_sale_basedata_di
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=udi.ods_supply_scm_material_unit_conversion_view_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--功能说明：门店菜品销量psd
--加工逻辑：取门店近8周的工作日/节假日酒水销量，计算均值和方差
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH details AS
 (SELECT a.shop_id,
         b.store_code,
         a.material_code,
         a.busi_date AS ds,
         ABS(ROUND(a.change_amount, 2)) AS sale_quantity,
         a.material_unit_name,
         a.material_unit_code,
         IF(c.day_type = 0, 0, 1) AS day_type,
         c.is_holiday,
         c.holiday_tag,
         IF(d.is_type IS NULL, 0, 1) AS is_new
    FROM alg_prd.dws_chain_scm_material_change_record_df a
    JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT('cmdm.dim_pub_store_basic')
     AND b.pos_store_id = a.shop_id
     AND b.store_status_code = 0
     AND b.store_type = '大陆'
   INNER JOIN (SELECT a.date_key AS ds,
                     a.month_of_year AS month,
                     a.day_of_week AS weekday,
                     CASE
                       WHEN a.is_holiday = 1 THEN
                        8
                       WHEN a.holiday_tag = '节前一天' OR
                            a.other_holiday_tag = '节前一天' THEN
                        5
                       WHEN a.holiday_tag IS NOT NULL AND
                            a.holiday_tag != '重阳节' THEN
                        8
                       WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
                        0
                       WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
                        a.day_of_week
                       WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
                        a.day_of_week
                       ELSE
                        0
                     END AS day_type,
                     a.is_weekend,
                     a.is_holiday,
                     a.is_working_day,
                     a.holiday_tag,
                     'black' AS flag
                FROM alg_prd.dim_date a
               WHERE a.date_key >= '20240101') c
      ON c.ds = a.busi_date
    LEFT JOIN alg_prd.dws_algo_new_material_sale_trend_df d
      ON d.ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df')
     AND d.pos_store_id = a.shop_id
     AND d.material_code = a.material_code
   WHERE a.ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND a.busi_date >= '${bizdate_55}'
     AND a.busi_date < '${today}'
     AND NOT EXISTS
   (SELECT 1
            FROM alg_prd.ods_black_list_day_psd e
           WHERE (e.shop_id = '*' OR e.shop_id = a.shop_id)
             AND (e.material_code = '*' OR e.material_code = a.material_code)
             AND a.busi_date >= e.begin_date
             AND a.busi_date <= e.end_date
             AND e.flag = c.flag)),
st AS
 (SELECT DISTINCT a.store_code, a.material_code, a.material_unit_code
    FROM details a),
-- 确保包括高低峰日
st_day AS
 (SELECT a.*, 0 AS day_type
    FROM st a
  UNION
  SELECT b.*, 1 AS day_type
    FROM st b),
st_sum AS
 (SELECT a.store_code,
         a.material_code,
         a.day_type,
         ROUND(AVG(a.sale_quantity), 2) AS avg,
         ROUND(STDDEV(a.sale_quantity), 2) AS sd
    FROM details a
   WHERE (a.is_holiday = 0 AND a.holiday_tag IS NULL AND
         (a.ds < '20250120' OR a.ds > '20250209') AND a.is_new = 0)
      OR a.is_new = 1
   GROUP BY a.store_code, a.material_code, a.day_type),
base AS
 (SELECT a.store_code,
         a.material_code,
         a.material_unit_code,
         a.day_type,
         b.avg,
         b.sd,
         MIN(b.avg) OVER(PARTITION BY a.store_code, a.material_code) AS min_avg,
         MIN(b.sd) OVER(PARTITION BY a.store_code, a.material_code) AS min_sd
    FROM st_day a
    LEFT JOIN st_sum b
      ON b.store_code = a.store_code
     AND b.material_code = a.material_code
     AND b.day_type = a.day_type),
base2 AS
 (SELECT a.store_code,
         a.material_code,
         a.material_unit_code,
         a.day_type,
         NVL(a.avg, NVL(a.min_avg, 0)) AS avg,
         NVL(a.sd, NVL(a.min_sd, 0)) AS sd
    FROM base a)

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_psd_di PARTITION(ds = '${bizdate}')
SELECT a.store_code,
       a.material_code,
       '',
       a.material_unit_code,
       b.ds AS biz_date,
       CAST(avg AS float) AS sale_avg,
       CAST(sd AS float) AS sale_standard,
       '${bizdate}' AS calc_date,
       GETDATE() AS etl_time,
       'N' AS if_fg_dish
  FROM base2 a
 INNER JOIN (SELECT a.date_key AS ds,
                    a.month_of_year AS month,
                    a.day_of_week AS weekday,
                    CASE
                      WHEN a.is_holiday = 1 THEN
                       8
                      WHEN a.holiday_tag = '节前一天' OR
                           a.other_holiday_tag = '节前一天' THEN
                       5
                      WHEN a.holiday_tag IS NOT NULL AND
                           a.holiday_tag != '重阳节' THEN
                       8
                      WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
                       0
                      WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
                       a.day_of_week
                      WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
                       a.day_of_week
                      ELSE
                       0
                    END AS day_type,
                    a.is_weekend,
                    a.is_holiday,
                    a.is_working_day,
                    a.holiday_tag
               FROM alg_prd.dim_date a
              WHERE a.date_key > '${bizdate}'
                AND a.date_key <=
                    TO_CHAR(DATE_ADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8),
                            'yyyymmdd')) b
    ON IF(b.day_type = 0, 0, 1) = a.day_type
 WHERE a.material_unit_code IS NOT NULL;
