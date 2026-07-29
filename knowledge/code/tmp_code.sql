--odps sql 
--********************************************************************--
--创建时间:2026-06-08 19:08:33
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- SELECT 
--     *
-- FROM 
--     -- cmdm.dim_mbr_basic -- 会员基础信息表
--     -- edw_prd.dwd_trd_pos_bill_di -- 支付账单事实表
--     -- udi.ods_pos_shop_cloud_operate_bill_log_di -- 商场操作日志
--     edw_prd.dwd_trd_pos_paybill_di -- 支付方式事实明细表

--     -- edw_prd.dwd_mbr_score_detail_df --会员捞币明细表
--     -- edw_prd.dwd_mbr_growth_detail_di -- 会员成长值明细表

-- WHERE 
--     ds = '20260607'
-- limit 100;



-- 排查目标：手机号 18367807147 / 会员ID 0100000054580554 是否被月度快照逻辑命中。
-- 背景：本地下载的 DataWorks_数据开发_20260608212403_0.csv 只有 9999 行数据，疑似 DataWorks 导出/预览截断到 10000 行。
-- 先跑 Query 1。如果 Query 1 有结果，说明月度快照逻辑命中了，之前只是导出结果被截断。
-- 如果 Query 1 没结果，再跑 Query 2 看 20220201 等关键分区里该会员的手机号到底是什么。

-- Query 1：复用月度快照口径，只查这个手机号是否能匹配到会员。
WITH input_mobile AS (
    SELECT '18367807147' AS search_mobile
),
mbr_match AS (
    SELECT /*+ MAPJOIN(i) */
        i.search_mobile,
        b.mbr_id,
        MIN(b.reg_time) AS matched_reg_time,
        MIN(b.ds) AS first_match_ds,
        MAX(b.ds) AS last_match_ds,
        COUNT(DISTINCT b.ds) AS matched_snapshot_cnt
    FROM input_mobile i
    JOIN cmdm.dim_mbr_basic b
        ON ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') = i.search_mobile
    WHERE b.ds IN ('20200101', '20200201', '20200301', '20200401', '20200501', '20200601', '20200701', '20200801', '20200901', '20201001', '20201101', '20201201', '20210101', '20210201', '20210301', '20210401', '20210501', '20210601', '20210701', '20210801', '20210901', '20211001', '20211101', '20211201', '20220101', '20220201', '20220301', '20220401', '20220501', '20220601', '20220701', '20220801', '20220901', '20221001', '20221101', '20221201', '20230101', '20230201', '20230301', '20230401', '20230501', '20230601', '20230701', '20230801', '20230901', '20231001', '20231101', '20231201', '20240101', '20240201', '20240301', '20240401', '20240501', '20240601', '20240701', '20240801', '20240901', '20241001', '20241101', '20241201', '20250101', '20250201', '20250301', '20250401', '20250501', '20250601', '20250701', '20250801', '20250901', '20251001', '20251101', '20251201', '20260101', '20260201', '20260301', '20260401', '20260501', '20260601')
      AND NVL(b.mbr_id, '') <> ''
    GROUP BY
        i.search_mobile,
        b.mbr_id
)
SELECT
    search_mobile,
    mbr_id,
    matched_reg_time,
    first_match_ds,
    last_match_ds,
    matched_snapshot_cnt
FROM mbr_match
WHERE search_mobile = '18367807147'
ORDER BY mbr_id
;

-- Query 2：直接看该会员在关键日期分区中的手机号状态。
-- 重点看 ds='20220201' 这一行的 decrypted_mobile 是否为 18367807147。
SELECT
    ds,
    mbr_id,
    ENCRYPT_DECRYPT(mbr_mobile, 'decrypt') AS decrypted_mobile,
    reg_time,
    mbr_status_name,
    mbr_status_code
FROM cmdm.dim_mbr_basic
WHERE mbr_id = '0100000054580554'
  AND ds IN ('20220101', '20220126', '20220201', '20220209', '20220210', '20220301')
ORDER BY ds
;

-- Query 3：如果只想确认最终主查询是否能出这个手机号，可在主查询最外层加：
-- WHERE m.search_mobile = '18367807147'
-- 这样不会受 DataWorks 前 10000 行导出限制影响。
