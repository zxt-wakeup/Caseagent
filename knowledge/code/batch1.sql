--odps sql 
--********************************************************************--
--创建时间:2026-06-08 20:00:59
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 新手机号月度快照小批量版：第 13/15 批，按手机号升序切分，本批 100 个手机号。
-- 本批手机号范围：17821963940 ~ 18362924149。
-- 直接根据手机号查询注册记录及消费记录，不落临时表。
-- 输入来源：/Users/cheney/Desktop/phone_nums.txt，全量去重 1495 个手机号；本批 100 个手机号。
-- 会员历史匹配口径：从 20200101 开始，只扫描每月 1 号分区，共 78 个分区。
-- 当前关联手机号/注册时间：沿用上版逻辑，使用快照 ds='20260607' 回填。
-- 消费、POS、支付、捞币、成长值起始日期：20200101。
-- 风险：如果某手机号只在两个 1 号快照之间短暂绑定过，月度抽样会漏掉这段历史关系。
-- 输出字段：查找手机号、会员id、当前关联手机号、注册时间、消费门店、消费时间、消费账单号、消费pos账单号、消费桌号、账单原始金额、实际收入、优惠金额、捞币、成长值、支付方式。

WITH input_mobile AS (
    SELECT
        TRANS_ARRAY(0, ',', '17821963940,17821963941,17821964286,17821964365,17821981240,17821983245,17821984542,17821984842,17821984917,17821984974,17821984985,17821985384,17821985614,17852586787,17857091211,17858851218,17859710061,17895607964,17895821391,17895836040,17895961705,17895965065,18001173407,18005356678,18006776905,18013717272,18015503355,18041212171,18041694579,18050694724,18065915139,18069664555,18117737191,18118218999,18120763118,18130138373,18156053588,18159591950,18161969519,18207323305,18212771945,18216575223,18250197183,18250692014,18250692064,18250692114,18250692242,18250692349,18250692742,18252095742,18252727633,18255900709,18260070439,18260070840,18260070848,18260071724,18260071743,18260072495,18260072894,18260073407,18260073925,18260073940,18260081194,18260081647,18260082224,18260082354,18260082472,18260082764,18260083014,18260083040,18260083043,18260083147,18260083164,18260083204,18260083234,18260084191,18270771236,18286959945,18292492977,18310033403,18321340256,18350073810,18350644691,18359669451,18360868865,18362285777,18362923004,18362923014,18362923405,18362923434,18362923465,18362923645,18362923724,18362923745,18362923848,18362924028,18362924034,18362924035,18362924095,18362924149') AS (search_mobile)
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
