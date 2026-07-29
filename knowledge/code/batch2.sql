--odps sql 
--********************************************************************--
--创建时间:2026-06-08 20:02:13
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 新手机号月度快照小批量版：第 14/15 批，按手机号升序切分，本批 100 个手机号。
-- 本批手机号范围：18362924230 ~ 18626065971。
-- 直接根据手机号查询注册记录及消费记录，不落临时表。
-- 输入来源：/Users/cheney/Desktop/phone_nums.txt，全量去重 1495 个手机号；本批 100 个手机号。
-- 会员历史匹配口径：从 20200101 开始，只扫描每月 1 号分区，共 78 个分区。
-- 当前关联手机号/注册时间：沿用上版逻辑，使用快照 ds='20260607' 回填。
-- 消费、POS、支付、捞币、成长值起始日期：20200101。
-- 风险：如果某手机号只在两个 1 号快照之间短暂绑定过，月度抽样会漏掉这段历史关系。
-- 输出字段：查找手机号、会员id、当前关联手机号、注册时间、消费门店、消费时间、消费账单号、消费pos账单号、消费桌号、账单原始金额、实际收入、优惠金额、捞币、成长值、支付方式。

WITH input_mobile AS (
    SELECT
        TRANS_ARRAY(0, ',', '18362924230,18362924236,18362924291,18362924299,18362930094,18362930347,18362930409,18362930412,18362930418,18362930429,18362930463,18362930493,18362930499,18362930564,18362930648,18362930684,18362930745,18362931248,18362931438,18362931468,18362931472,18362931474,18362931478,18362931524,18362931624,18362931794,18362931804,18362932034,18362932064,18362932094,18362932324,18362932341,18362932594,18362932748,18362932774,18362932784,18362932843,18362932847,18362933064,18362933134,18362933147,18362933164,18362933184,18362933194,18362933412,18362933438,18362933461,18366920555,18367807147,18368494575,18369750666,18370401687,18382166820,18413324211,18413324481,18413496211,18479302367,18500971000,18505023878,18505237288,18507990723,18507991256,18507999829,18508446692,18523438231,18523942524,18531664333,18550144725,18550148492,18552015602,18552093517,18552327118,18556884907,18559731634,18559734350,18559734659,18577537258,18579036761,18579039739,18579039865,18580154442,18580336143,18580403634,18580484855,18580498626,18580554429,18584631433,18597162005,18601143079,18603069977,18607990476,18607990672,18610401091,18611226464,18612810602,18623104242,18623182644,18623368544,18623373144,18626065971') AS (search_mobile)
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
