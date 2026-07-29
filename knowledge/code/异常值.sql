--odps sql 
--********************************************************************--
--创建时间:2025-03-12 14:08:41
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
a.material_code,a.category_name,b.material_name 
FROM (SELECT *  from udi.ods_chain_scm_material_category_rel_df 
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_category_rel_df') 
        AND category_name like '%酒%') a
LEFT JOIN (
    SELECT * from uds.ads_supply_scm_material_unit_conversion_view_df
    WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
 )b on a.material_code = b.material_code
;

SELECT *
FROM
    alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
limit 100;

SELECT 
    shop_id,material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
FROM
    alg_prd.dws_chain_scm_material_change_record_df a 
WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
AND change_type = 'REDUCE_SALE'
AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
GROUP BY 
    shop_id,material_code;
    

WITH details AS
 (SELECT a.shop_id,
         b.store_code,
         a.shop_name,
         b.area_city_id,
         a.material_code,
         e.material_name,
         e.category_name,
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
                     a.holiday_tag
                FROM alg_prd.dim_date a
               WHERE a.date_key >= '20240101') c
      ON c.ds = a.busi_date
    LEFT JOIN alg_prd.dws_algo_new_material_sale_trend_df d
      ON d.ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df')
     AND d.pos_store_id = a.shop_id
     AND d.material_code = a.material_code
    LEFT JOIN (
        SELECT 
        a.material_code,a.category_name,b.material_name 
        FROM (SELECT *  from udi.ods_chain_scm_material_category_rel_df 
            WHERE ds = MAX_PT ('udi.ods_chain_scm_material_category_rel_df') 
                AND category_name like '%酒%'
            ) a
        LEFT JOIN (
            SELECT * from uds.ads_supply_scm_material_unit_conversion_view_df
            WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
        )b on a.material_code = b.material_code
        GROUP BY a.material_code,a.category_name,b.material_name 
    ) e ON e.material_code = a.material_code
   WHERE a.ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND a.busi_date >= '${T-60}'
     AND a.busi_date <= '${T-1}' and e.category_name like '%酒%'
    ),
base AS
 (SELECT *,
         AVG(IF(a.day_type = 1, a.sale_quantity, NULL)) OVER(PARTITION BY a.store_code, a.material_code) sale_quantity_avg,
         PERCENTILE_APPROX(IF(a.day_type = 1, a.sale_quantity, NULL), 0.25) OVER(PARTITION BY a.store_code, a.material_code) AS peak25,
         PERCENTILE_APPROX(IF(a.day_type = 1, a.sale_quantity, NULL), 0.5) OVER(PARTITION BY a.store_code, a.material_code) AS peak50,
         PERCENTILE_APPROX(IF(a.day_type = 1, a.sale_quantity, NULL), 0.75) OVER(PARTITION BY a.store_code, a.material_code) AS peak75
    FROM details a
   WHERE (a.is_holiday = 0 AND a.holiday_tag IS NULL AND
         (a.ds < '20250120' OR a.ds > '20250209') AND a.is_new = 0)
      OR a.is_new = 1)

SELECT a.store_code,
       a.shop_name,
       a.material_code,
       a.material_name,
       a.category_name,
       a.ds,
       a.day_type,
       a.is_holiday,
       a.holiday_tag,
       a.is_new,
       a.sale_quantity,
       a.sale_quantity_avg,
       a.peak25,
       a.peak50,
       a.peak75,
       a.peak75 + 1.5 * (a.peak75 - a.peak25) AS peak75_15,
       a.peak75 + 15 AS peak75_15_1,
       (a.peak75 + 1.5 * (a.peak75 - a.peak25)) - sale_quantity peak75_15_sale
  FROM base a
 WHERE a.sale_quantity > a.peak50 + 1.5 * (a.peak75 - a.peak25)
 and a.sale_quantity > a.peak75 + 15
 ORDER BY a.store_code, a.material_code, a.ds