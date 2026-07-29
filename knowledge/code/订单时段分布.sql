--odps sql 
--********************************************************************--
--创建时间:2025-01-10 15:44:57
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT t.store_code,
       t.store_name,
       t.ds,
       t2.month,
       t2.weekday,
       t2.day_type,
       t.time_slot,
       COUNT(DISTINCT t.mbr_id) AS mbr_num,
       COUNT(DISTINCT t.bill_no) AS bill_num,
       SUM(t.table_num) AS table_num
  FROM (SELECT a.store_code,
               a.store_name,
               a.mbr_id,
               a.bill_no,
               a.open_time,
               a.bill_time,
               CASE
                 WHEN a.time_slot < 7 THEN
                  TO_CHAR(DATE_SUB(a.open_time, 1), 'yyyymmdd')
                 ELSE
                  TO_CHAR(a.open_time, 'yyyymmdd')
               END AS ds,
               CAST(IF(a.time_slot < 7, a.time_slot + 24, a.time_slot) AS INT) AS time_slot,
               a.busi_table_cou AS table_num
          FROM edw_prd.dws_mbr_pos_bill_di a
         WHERE a.ds >= '20241201'
           AND a.store_type = '大陆'
           AND a.sales_mode = 1
           AND a.account_money > 0) t
  LEFT JOIN (SELECT TO_CHAR(a.date_time, 'yyyymmdd') AS ds,
                    a.month_of_year AS month,
                    a.day_of_week AS weekday,
                    CASE
                      WHEN a.is_working_day = 1 THEN
                       0
                      WHEN a.is_weekend = 1 AND a.is_holiday = 0 THEN
                       a.day_of_week
                      ELSE
                       8
                    END AS day_type
               FROM cmdm.dim_date_ya a
              WHERE TO_CHAR(a.date_time, 'yyyymmdd') >= '20240101') t2
    ON t2.ds = t.ds
 WHERE t.ds >= '20241216'
   AND t.ds <= '20250112'
 GROUP BY t.store_code,
          t.store_name,
          t.ds,
          t2.month,
          t2.weekday,
          t2.day_type,
          t.time_slot
