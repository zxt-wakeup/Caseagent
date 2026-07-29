--odps sql 
--********************************************************************--
--创建时间:2024-11-25 16:10:00
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- DESC EXTENDED edw_prd.dwd_mbr_growth_detail_di
-- SELECT *
--   FROM edw_prd.dwd_mbr_score_detail_df a
--  WHERE a.ds = '20250213'
--    AND a.is_invalid = 1
--    AND a.change_type = 1

-- SELECT * FROM edw_prd.dim_mbr_score_code_df a WHERE a.ds = '20250216'
-- SELECT *
--   FROM edw_prd.dwd_mbr_score_detail_df a
--  WHERE a.ds = '20250216'
--    AND a.change_type = 1
--    AND a.source_code IN (14, 26, 108, 134, 137)

-- WITH mbr_bill AS
--  (SELECT a.mbr_id, '${t-1}' AS ds, COUNT(DISTINCT a.bill_no) AS bill_num
--     FROM edw_prd.dwd_trd_pos_bill_di a
--    WHERE a.ds >= '${t-2}'
--      AND TO_CHAR(a.open_time, 'yyyymmdd') = '${t-1}'
--      AND a.pay_status = '2'
--      AND a.mbr_id IS NOT NULL
--    GROUP BY a.mbr_id
--   HAVING COUNT(DISTINCT a.bill_no) >= 4),
-- mbr_score AS
--  (SELECT a.mbr_id,
--          a.ds,
--          SUM(IF(a.source_code IN (2, 26, 108, 134, 137), a.score_num, 0)) AS non_store_score_num,
--          SUM(a.score_num) AS score_num
--     FROM edw_prd.dwd_mbr_score_detail_df a
--    WHERE a.ds = '${t-1}'
--      AND a.change_type = 1
--    GROUP BY a.mbr_id, a.ds)
-- SELECT *
--   FROM mbr_bill a
--  INNER JOIN mbr_score b
--     ON b.mbr_id = a.mbr_id
--    AND b.ds = a.ds

SELECT *
  FROM alg_prd.dws_algo_new_material_sale_trend_df a
  LEFT ANTI
  JOIN (SELECT DISTINCT a.shop_id, a.material_code
          FROM alg_prd.dws_chain_scm_material_change_record_df a
         WHERE a.ds =
               MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
           AND a.change_type = 'REDUCE_SALE'
           AND TO_DATE(a.busi_date, 'yyyymmdd') <
               TO_DATE('${today-14}', 'yyyymmdd')) b
    ON b.shop_id = a.pos_store_id
   AND b.material_code = a.material_code
 WHERE a.ds = '20250219'
   AND a.pos_store_id = 'C13352CDB8000000A60000000016E000'
   AND a.material_code = '4031728'
