--odps sql 
--********************************************************************--
--创建时间:2026-06-09 13:40:51
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 新手机号月度快照小批量版：第 10/15 批，按手机号升序切分，本批 100 个手机号。
-- 本批手机号范围：17033407517 ~ 17109681909。
-- 直接根据手机号查询注册记录及消费记录，不落临时表。
-- 输入来源：/Users/cheney/Desktop/phone_nums.txt，全量去重 1495 个手机号；本批 100 个手机号。
-- 会员历史匹配口径：从 20200101 开始，只扫描每月 1 号分区，共 78 个分区。
-- 当前关联手机号/注册时间：沿用上版逻辑，使用快照 ds='20260607' 回填。
-- 消费、POS、支付、捞币、成长值起始日期：20200101。
-- 风险：如果某手机号只在两个 1 号快照之间短暂绑定过，月度抽样会漏掉这段历史关系。
-- 输出字段：查找手机号、会员id、当前关联手机号、注册时间、消费门店、消费时间、消费账单号、消费pos账单号、消费桌号、账单原始金额、实际收入、优惠金额、捞币、成长值、支付方式。

WITH input_mobile AS (
    SELECT
        TRANS_ARRAY(0, ',', '17033407517,17033407518,17033407523,17033407524,17033497973,17037656199,17041182028,17041182155,17041182338,17041182455,17041182628,17041182755,17041182880,17041182955,17044529959,17044529987,17049531754,17050509319,17050548804,17050577441,17050589047,17050639135,17050639254,17050639364,17050639403,17050639419,17050639483,17050639484,17050639485,17050639614,17050639714,17050683843,17050684043,17050684051,17050684221,17050684624,17050684778,17050684861,17050684931,17050684932,17050684934,17050684959,17050684960,17050684970,17050685036,17050685057,17050685058,17050685073,17050702600,17050730067,17050757177,17050762113,17050762145,17050762325,17050799707,17050980100,17052931220,17053539829,17060820062,17060820090,17060829904,17061583036,17061742002,17064912284,17064912287,17065455287,17065455289,17065455299,17065455308,17065455311,17065455328,17065455338,17067616855,17067616857,17068216914,17069881142,17070269259,17077452371,17077458095,17080738412,17082703844,17082703854,17082704167,17082952993,17086227777,17086374724,17086374725,17086374726,17097096429,17101285458,17102440696,17102440701,17102440703,17104209919,17104671420,17105531742,17105534656,17108202983,17108202985,17109681909') AS (search_mobile)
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
