--odps sql 
--********************************************************************--
--创建时间:2025-01-18 18:09:28
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH out_qty AS
 (SELECT a.shop_id,
         a.material_code,
         a.busi_date,
         ABS(a.change_amount) AS sale_quantity,
         a.material_unit_name AS material_base_unit_name,
         a.material_unit_code AS material_base_unit_code,
         c.weekday,
         c.day_flag,
         ROW_NUMBER() OVER(PARTITION BY a.shop_id, a.material_code, c.weekday ORDER BY busi_date DESC) AS rn
    FROM alg_prd.dws_chain_scm_material_change_record_df a
    LEFT ANTI
    JOIN alg_prd.ods_black_list_day b
      ON b.ds = a.busi_date
     AND b.source in ('manual', 'low_sale', 'cp')
     AND b.store_code = '*'
     AND b.category = '*'
     AND b.dish_code = '*'
    LEFT JOIN (SELECT TO_CHAR(a.date_time, 'yyyymmdd') AS ds,
                     a.day_of_week AS weekday,
                     a.is_holiday,
                     CASE
                       WHEN TO_CHAR(a.date_time, 'yyyymmdd') IN
                            ('20241224',
                             '20241225',
                             '20241231',
                             '20250101',
                             '20250212',
                             '20250214',
                             '20250308') THEN
                        0
                       WHEN TO_CHAR(a.date_time, 'yyyymmdd') >= '20250120' AND
                            TO_CHAR(a.date_time, 'yyyymmdd') <= '20250209' THEN
                        0
                       ELSE
                        1
                     END AS day_flag
                FROM cmdm.dim_date_ya a
               WHERE TO_CHAR(a.date_time, 'yyyymmdd') >= '20240101') c
      ON c.ds = a.busi_date
   WHERE a.ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND TO_DATE(a.busi_date, 'yyyymmdd') BETWEEN
         TO_DATE('${today-42}', 'yyyymmdd') AND
         TO_DATE('${today}', 'yyyymmdd')
     AND c.day_flag = 1
     AND c.is_holiday = 0),
out_qty_base AS
 (SELECT shop_id,
         material_code,
         busi_date,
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
   WHERE a.rn2 <= 6
   GROUP BY a.shop_id, a.material_code),
out_qty_max AS
 (SELECT a.shop_id,
         a.material_code,
         ROUND(AVG(a.sale_quantity), 2) AS out_qty_max
    FROM out_qty_base a
   WHERE a.rn3 <= 4
   GROUP BY a.shop_id, a.material_code),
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

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_avg_dailysales_fix_df PARTITION(ds = '${bizdate}')
SELECT a.shop_id,
       a.shop_name,
       a.material_name,
       a.material_code,
       b.out_qty_mean,
       b.material_base_unit_name,
       b.material_base_unit_code,
       CAST(TO_CHAR(GETDATE(), 'yyyymmddhhmiss') AS BIGINT) AS version,
       d.out_qty_max,
       c.out_qty_min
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
