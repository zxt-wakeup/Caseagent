--odps sql 
--********************************************************************--
--创建时间:2025-01-20 22:42:31
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH fcst_bias AS
 (SELECT a.store_code,
         a.fcst_ds,
         (b.actl_table_num - a.fcst_table_num) / a.fcst_table_num AS fcst_bias,
         CASE
           WHEN (b.actl_table_num - a.fcst_table_num) / a.fcst_table_num <
                -0.05 THEN
            -1
           WHEN (b.actl_table_num - a.fcst_table_num) / a.fcst_table_num > 0.05 THEN
            1
           ELSE
            0
         END AS fcst_flag
    FROM alg_prd.ads_sales_fcst_store_table_dly_df a
    LEFT JOIN (SELECT t.store_code, t.ds, SUM(t.table_num) AS actl_table_num
                FROM (SELECT a.store_code,
                             a.bill_no,
                             a.open_time,
                             a.bill_time,
                             CASE
                               WHEN a.time_slot <= 7 THEN
                                TO_CHAR(DATE_SUB(a.open_time, 1), 'yyyymmdd')
                               ELSE
                                TO_CHAR(a.open_time, 'yyyymmdd')
                             END AS ds,
                             a.busi_table_cou AS table_num
                        FROM edw_prd.dws_mbr_pos_bill_di a
                       WHERE a.ds >= '${today_10}'
                         AND a.store_type = '大陆'
                         AND a.sales_mode = 1
                         AND a.account_money > 0) t
               GROUP BY t.store_code, t.ds) b
      ON b.store_code = a.store_code
     AND b.ds = a.fcst_ds
   WHERE a.ds = '${today_2}'
     AND a.fcst_ds >= '${today_2}'
     AND a.fcst_ds < '${today}'),
adjust_ratio AS
 (SELECT *
    FROM (SELECT a.store_code,
                 ROUND(AVG(a.fcst_bias), 2) AS adjust_ratio,
                 SUM(a.fcst_flag) AS fcst_flag
            FROM fcst_bias a
           GROUP BY a.store_code) t
   WHERE t.fcst_flag IN (-2, 2))

INSERT OVERWRITE TABLE alg_prd.ads_sales_fcst_store_table_dly_df PARTITION(ds = '${bizdate}')
SELECT a.store_code,
       a.fcst_ds,
       a.weekday,
       a.day_type,
       a.city_id,
       a.fcst_table_num,
       CASE
         WHEN a.fcst_ds = '${today}' AND
              a.fcst_ds NOT IN ('20250128', '20250129', '20250130', '20250131') AND
              b.adjust_ratio IS NOT NULL THEN
          ROUND(1 + b.adjust_ratio, 2)
         ELSE
          a.adjust_ratio
       END AS adjust_ratio,
       CASE
         WHEN a.fcst_ds = '${today}' AND
              a.fcst_ds NOT IN ('20250128', '20250129', '20250130', '20250131') AND
              b.adjust_ratio IS NOT NULL THEN
          CAST(ROUND(a.fcst_table_num * (1 + b.adjust_ratio), 0) AS INT)
         ELSE
          a.adjust_fcst_table_num
       END AS adjust_fcst_table_num
  FROM alg_prd.ads_sales_fcst_store_table_dly_df a
  LEFT JOIN adjust_ratio b
    ON b.store_code = a.store_code
 WHERE a.ds = '${today_2}'
