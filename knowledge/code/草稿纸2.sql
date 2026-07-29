--odps sql 
--********************************************************************--
--创建时间:2024-01-03 16:29:21
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

----
select * from alg_prd.ads_algo_material_recommend_check_df
 WHERE ds='2025070111' and store_name='慈溪一店' and material_code='4732881';


-- ---
-- SELECT 
--         shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
--     FROM 
--         alg_prd.ads_algo_material_avg_dailysales_fix_df 
--     WHERE 
--         ds = '20250630' and shop_name='慈溪一店' and material_code='4732881';

---

set odps.sql.type.system.odps2 = true;

WITH details AS
 (SELECT a.shop_id,
         a.material_code,
         a.busi_date AS ds,
         ABS(a.change_amount) AS sale_quantity,
         a.material_unit_name AS material_base_unit_name,
         a.material_unit_code AS material_base_unit_code,
         c.week_day,
         c.date_attribute,
         c.sales_blacklist,
         IF(d.is_type IS NULL, 0, 1) AS is_new
    FROM alg_prd.dws_chain_scm_material_change_record_df a
    LEFT ANTI
    JOIN alg_prd.ods_black_list_day b
      ON b.ds = a.busi_date
     AND b.source in ('manual', 'low_sale', 'cp')
     AND b.store_code = '*'
     AND b.category = '*'
     AND b.dish_code = '*'

    LEFT JOIN (
        SELECT 
            TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day
            ,date_attribute
            ,sales_blacklist
        FROM 
            alg_prd.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df'))c 
      ON c.use_date = a.busi_date
    LEFT JOIN alg_prd.dws_algo_new_material_sale_trend_df d
      ON d.ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df')
     AND d.pos_store_id = a.shop_id
     AND d.material_code = a.material_code
    LEFT JOIN 
    (select * from 
        alg_prd.dws_chain_scm_material_change_stat_percentiles_df
        where ds='${bizdate}'
         and category_name like '%酒%' and is_new='0'
    )e
    ON a.shop_id = e.shop_id and a.material_code=e.material_code
   WHERE a.ds = '${bizdate}'
     AND a.change_type = 'REDUCE_SALE'
     AND TO_DATE(a.busi_date, 'yyyymmdd') BETWEEN
         TO_DATE('${today-42}', 'yyyymmdd') AND
         TO_DATE('${today}', 'yyyymmdd')
    AND (e.material_code is NULL 
        OR ABS(NVL(change_amount,0))/e.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=e.sales_threshold_2) 
    and a.material_code='4732881' and a.shop_name='慈溪一店'
),
out_qty AS
 (SELECT a.*,
         ROW_NUMBER() OVER(PARTITION BY a.shop_id, a.material_code, a.week_day ORDER BY a.ds DESC) AS rn
    FROM details a
   WHERE (nvl(sales_blacklist,0)=0 AND a.is_new = 0)
      OR a.is_new = 1),
out_qty_base AS
 (SELECT shop_id,
         material_code,
         ds,
         sale_quantity,
         material_base_unit_name,
         material_base_unit_code,
         rn,
         ROW_NUMBER() OVER(PARTITION BY shop_id, material_code ORDER BY sale_quantity) AS rn2,
         ROW_NUMBER() OVER(PARTITION BY shop_id, material_code ORDER BY sale_quantity DESC) AS rn3
    FROM out_qty
   WHERE rn <= 2),
out_qty_mean AS
 (SELECT a.shop_id,
         a.material_code,
         material_base_unit_name,
         material_base_unit_code,
         ROUND(AVG(a.sale_quantity), 2) AS out_qty_mean
    FROM out_qty_base a
   WHERE a.rn = 1
   GROUP BY a.shop_id,
            a.material_code,
            a.material_base_unit_name,
            a.material_base_unit_code),
out_qty_min AS
 (SELECT a.shop_id,
         a.material_code,
         ROUND(AVG(a.sale_quantity), 2) AS out_qty_min
    FROM out_qty_base a
   WHERE a.rn2 <= 8
   GROUP BY a.shop_id, a.material_code),
out_qty_max AS
 (SELECT a.shop_id,
         a.material_code,
         ROUND(AVG(a.sale_quantity), 2) AS out_qty_max
    FROM out_qty_base a
   WHERE a.rn3 <= 6
   GROUP BY a.shop_id, a.material_code)
select *     FROM out_qty_base a
   WHERE a.rn3 <= 6;


name AS
 (SELECT a.shop_id,
         MAX(a.shop_name) AS shop_name,
         NVL(c.material_code, a.material_code) AS material_code,
         MAX(NVL(c.material_name, a.material_name)) AS material_name
    FROM (SELECT shop_id,
                 MAX(shop_name) AS shop_name,
                 material_code,
                 MAX(material_name) AS material_name
            FROM udi.ods_chain_scm_material_change_record_df
           WHERE ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
             AND change_type = 'REDUCE_SALE'
             AND change_time BETWEEN
                 CONCAT(TO_CHAR(TO_DATE('${today-42}', 'yyyymmdd'),
                                'yyyy-mm-dd'),
                        ' ',
                        '08:00:00') AND
                 CONCAT(TO_CHAR(TO_DATE('${today}', 'yyyymmdd'), 'yyyy-mm-dd'),
                        ' ',
                        '08:00:00')
             AND IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
                    TO_CHAR(change_time, 'yyyymmdd'),
                    TO_CHAR(dateadd(change_time, -1, 'dd'), 'yyyymmdd')) !=
                 '20241231'
           GROUP BY shop_id, material_code) a
    LEFT JOIN (SELECT material_code,
                     MAX(material_group_id) AS material_replace_code
                FROM alg_prd.src_jxc_scm_material_group_relation_df
               WHERE ds =
                     MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
                 AND dr = 'N'
               GROUP BY material_code) b
      ON a.material_code = b.material_code
    LEFT JOIN (SELECT material_code,
                     MAX(material_group_id) AS material_replace_code,
                     MAX(material_name) AS material_name
                FROM alg_prd.src_jxc_scm_material_group_relation_df
               WHERE ds =
                     MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
                 AND dr = 'N'
               GROUP BY material_code) c
      ON b.material_replace_code = c.material_replace_code
   GROUP BY a.shop_id, NVL(c.material_code, a.material_code))

SELECT a.shop_id,
       a.shop_name,
       a.material_name,
       a.material_code,
       b.out_qty_mean,
       b.material_base_unit_name,
       b.material_base_unit_code,
       CAST(TO_CHAR(GETDATE(), 'yyyymmddhhmiss') AS BIGINT) AS version,
       IF(d.out_qty_max = 0, c.out_qty_min, d.out_qty_max),
       IF(c.out_qty_min = 0, d.out_qty_max, c.out_qty_min)
  FROM name a
 INNER JOIN out_qty_mean b
    ON b.shop_id = a.shop_id
   AND b.material_code = a.material_code
 INNER JOIN out_qty_min c
    ON c.shop_id = a.shop_id
   AND c.material_code = a.material_code
 INNER JOIN out_qty_max d
    ON d.shop_id = a.shop_id
   AND d.material_code = a.material_code;


---
SELECT * from alg_prd.dws_chain_scm_material_change_record_df a
WHERE  a.material_code='4732881' and a.shop_name='慈溪一店' and ds='20250702';


--
SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N' and material_group_id='40223';
--
SELECT * from udi.ods_chain_scm_material_change_record_df
;


--
SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         a.change_amount       
    FROM udi.ods_chain_scm_material_change_record_df a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
     and a.material_code in (4005863, 4027679, 1013362, 4118392, 4118393, 4732881, 3023755, 3023756, 3023757, 4027642, 4003297, 4001034, 1001920, 4052470) and a.shop_name='慈溪一店'
;

---
SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,ds
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds >= '20250630' and shop_name='慈溪一店' and material_code='4732881';