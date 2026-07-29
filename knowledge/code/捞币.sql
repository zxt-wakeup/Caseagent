--odps sql 
--********************************************************************--
--创建时间:2025-02-20 15:51:20
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH mbr_bill AS
 (SELECT a.mbr_id,
         TO_CHAR(a.open_time, 'yyyymmdd') AS ds,
         COUNT(DISTINCT a.bill_no) AS bill_num
    FROM edw_prd.dwd_trd_pos_bill_di a
   WHERE a.ds >= '${t-2}'
     AND TO_CHAR(a.open_time, 'yyyymmdd') = '${t-1}'
     AND a.pay_status = '2'
     AND a.mbr_id IS NOT NULL
   GROUP BY a.mbr_id, TO_CHAR(a.open_time, 'yyyymmdd')
  HAVING COUNT(DISTINCT a.bill_no) >= 4),
mbr_score AS
 (SELECT a.mbr_id,
         TO_CHAR(a.create_time, 'yyyymmdd') ds,
         SUM(IF(a.source_code NOT IN
                (1, 5, 8, 13, 14, 15, 26, 108, 131, 134, 136, 137),
                a.score_num,
                0)) AS non_store_score_num,
         SUM(a.score_num) AS score_num
    FROM edw_prd.dwd_mbr_score_detail_df a
   WHERE a.ds = MAX_PT('edw_prd.dwd_mbr_score_detail_df')
     AND a.change_type = 1
   GROUP BY a.mbr_id,TO_CHAR(a.create_time, 'yyyymmdd'))
SELECT *
  FROM mbr_bill a
 INNER JOIN mbr_score b
    ON b.mbr_id = a.mbr_id
    AND b.ds = a.ds;

