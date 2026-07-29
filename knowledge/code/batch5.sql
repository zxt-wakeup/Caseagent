--odps sql 
--********************************************************************--
--创建时间:2026-06-09 13:41:37
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

set odps.sql.type.system.odps2 = true;

-- 新手机号月度快照小批量版：第 11/15 批，按手机号升序切分，本批 100 个手机号。
-- 本批手机号范围：17109681915 ~ 17268378875。
-- 直接根据手机号查询注册记录及消费记录，不落临时表。
-- 输入来源：/Users/cheney/Desktop/phone_nums.txt，全量去重 1495 个手机号；本批 100 个手机号。
-- 会员历史匹配口径：从 20200101 开始，只扫描每月 1 号分区，共 78 个分区。
-- 当前关联手机号/注册时间：沿用上版逻辑，使用快照 ds='20260607' 回填。
-- 消费、POS、支付、捞币、成长值起始日期：20200101。
-- 风险：如果某手机号只在两个 1 号快照之间短暂绑定过，月度抽样会漏掉这段历史关系。
-- 输出字段：查找手机号、会员id、当前关联手机号、注册时间、消费门店、消费时间、消费账单号、消费pos账单号、消费桌号、账单原始金额、实际收入、优惠金额、捞币、成长值、支付方式。

WITH input_mobile AS (
    SELECT
        TRANS_ARRAY(0, ',', '17109681915,17109877421,17112163701,17112744884,17118094243,17118625162,17118625169,17118625234,17118625239,17118625243,17120726001,17121452501,17121452502,17121452503,17121452504,17121452510,17126770025,17126770262,17126770601,17126771019,17128766885,17131791181,17131791182,17132171869,17132171870,17132172181,17134851487,17138451487,17138453447,17138724370,17138751487,17141182628,17141384179,17141384180,17141985817,17142571843,17142636481,17144782658,17145265713,17145265714,17145265715,17147204318,17150257259,17154170140,17159010618,17159184402,17159184403,17159184404,17159184405,17159184406,17159184412,17162945303,17162945465,17162945496,17162945593,17169137223,17169655217,17169655250,17169655257,17169655275,17171154787,17171154790,17171154792,17171260696,17172146021,17172146022,17177043710,17177676260,17189120958,17189120959,17189120960,17189122590,17189122591,17189122592,17189122593,17189122595,17189122853,17191794827,17191834596,17191834637,17191834753,17191835415,17191835424,17192200145,17192200147,17192200149,17192321842,17198033967,17198033985,17199124088,17199124089,17200934376,17268030651,17268031662,17268033695,17268037893,17268044846,17268378612,17268378793,17268378875') AS (search_mobile)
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
),
current_basic AS (
    SELECT /*+ MAPJOIN(m) */
        c.mbr_id,
        MAX(ENCRYPT_DECRYPT(c.mbr_mobile, 'decrypt')) AS current_mobile,
        MIN(c.reg_time) AS current_reg_time
    FROM (
        SELECT DISTINCT mbr_id
        FROM mbr_match
        WHERE mbr_id IS NOT NULL
    ) m
    JOIN cmdm.dim_mbr_basic c
        ON m.mbr_id = c.mbr_id
    WHERE c.ds = '20260607'
    GROUP BY
        c.mbr_id
),
mbr_enriched AS (
    SELECT
        i.search_mobile,
        m.mbr_id,
        cb.current_mobile,
        NVL(cb.current_reg_time, m.matched_reg_time) AS reg_time,
        m.first_match_ds,
        m.last_match_ds,
        m.matched_snapshot_cnt
    FROM input_mobile i
    LEFT JOIN mbr_match m
        ON i.search_mobile = m.search_mobile
    LEFT JOIN current_basic cb
        ON m.mbr_id = cb.mbr_id
),
bill_base AS (
    SELECT /*+ MAPJOIN(m) */
        m.search_mobile,
        m.mbr_id,
        a.ds,
        a.pos_id,
        a.store_name,
        a.bill_no,
        a.table_no,
        a.bill_time,
        a.bill_origin_money,
        a.actual_bill_money,
        a.reduce_money
    FROM mbr_enriched m
    JOIN edw_prd.dwd_trd_pos_bill_di a
        ON m.mbr_id = a.mbr_id
    WHERE a.ds >= '20200101'
      AND NVL(a.mbr_id, '') <> ''
),
bill_pos AS (
    SELECT /*+ MAPJOIN(m) */
        m.search_mobile,
        m.mbr_id,
        GET_JSON_OBJECT(a.detail, '$.bill.billNo') AS bill_no,
        MAX(NVL(a.table_bill_id, GET_JSON_OBJECT(a.detail, '$.bill.tableBillId'))) AS pos_bill_no
    FROM mbr_enriched m
    JOIN udi.ods_pos_shop_cloud_operate_bill_log_di a
        ON GET_JSON_OBJECT(a.detail, '$.message.customer.id') = m.mbr_id
    WHERE a.ds >= '20200101'
      AND NVL(GET_JSON_OBJECT(a.detail, '$.bill.billNo'), '') <> ''
    GROUP BY
        m.search_mobile,
        m.mbr_id,
        GET_JSON_OBJECT(a.detail, '$.bill.billNo')
),
pay_bill AS (
    SELECT
        a.pos_id,
        CONCAT_WS(';', COLLECT_SET(a.pay_way_name)) AS pay_way_name
    FROM edw_prd.dwd_trd_pos_paybill_di a
    JOIN (
        SELECT DISTINCT NVL(bp.pos_bill_no, b.pos_id) AS pos_id
        FROM bill_base b
        LEFT JOIN bill_pos bp
            ON b.search_mobile = bp.search_mobile
           AND b.mbr_id = bp.mbr_id
           AND b.bill_no = bp.bill_no
        WHERE NVL(bp.pos_bill_no, b.pos_id) IS NOT NULL
    ) x
        ON a.pos_id = x.pos_id
    WHERE a.ds >= '20200101'
      AND NVL(a.pay_way_name, '') <> ''
    GROUP BY
        a.pos_id
),
score_detail AS (
    SELECT /*+ MAPJOIN(m) */
        m.search_mobile,
        a.mbr_id,
        TO_CHAR(a.create_time, 'yyyyMMdd') AS score_ds,
        SUM(a.score_num) AS score_num
    FROM mbr_enriched m
    JOIN edw_prd.dwd_mbr_score_detail_df a
        ON m.mbr_id = a.mbr_id
    WHERE a.ds = '20260607'
      AND TO_CHAR(a.create_time, 'yyyyMMdd') >= '20200101'
    GROUP BY
        m.search_mobile,
        a.mbr_id,
        TO_CHAR(a.create_time, 'yyyyMMdd')
),
growth_detail AS (
    SELECT /*+ MAPJOIN(m) */
        m.search_mobile,
        a.mbr_id,
        a.ds,
        SUM(a.growth_num) AS growth_num
    FROM mbr_enriched m
    JOIN edw_prd.dwd_mbr_growth_detail_di a
        ON m.mbr_id = a.mbr_id
    WHERE a.ds >= '20200101'
      AND a.change_type = 1
    GROUP BY
        m.search_mobile,
        a.mbr_id,
        a.ds
)
SELECT
    m.search_mobile AS `查找手机号`,
    m.mbr_id AS `会员id`,
    m.current_mobile AS `当前关联手机号`,
    m.reg_time AS `注册时间`,
    b.store_name AS `消费门店`,
    b.bill_time AS `消费时间`,
    b.bill_no AS `消费账单号`,
    NVL(bp.pos_bill_no, b.pos_id) AS `消费pos账单号`,
    b.table_no AS `消费桌号`,
    b.bill_origin_money AS `账单原始金额`,
    b.actual_bill_money AS `实际收入`,
    b.reduce_money AS `优惠金额`,
    s.score_num AS `捞币`,
    g.growth_num AS `成长值`,
    p.pay_way_name AS `支付方式`
FROM mbr_enriched m
LEFT JOIN bill_base b
    ON m.search_mobile = b.search_mobile
   AND m.mbr_id = b.mbr_id
LEFT JOIN bill_pos bp
    ON b.search_mobile = bp.search_mobile
   AND b.mbr_id = bp.mbr_id
   AND b.bill_no = bp.bill_no
LEFT JOIN pay_bill p
    ON NVL(bp.pos_bill_no, b.pos_id) = p.pos_id
LEFT JOIN score_detail s
    ON b.search_mobile = s.search_mobile
   AND b.mbr_id = s.mbr_id
   AND TO_CHAR(b.bill_time, 'yyyyMMdd') = s.score_ds
LEFT JOIN growth_detail g
    ON b.search_mobile = g.search_mobile
   AND b.mbr_id = g.mbr_id
   AND TO_CHAR(b.bill_time, 'yyyyMMdd') = g.ds
ORDER BY
    m.search_mobile,
    m.mbr_id,
    b.bill_time,
    b.bill_no
;
