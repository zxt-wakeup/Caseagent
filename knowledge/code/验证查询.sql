--odps sql 
--********************************************************************--
--创建时间:2026-06-05 19:42:19
--创建者:沈程隆-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 不依赖以下无权限表：
-- 1. edw_prd.dwd_trd_pos_bill_di
-- 2. udi.ods_pos_shop_cloud_operate_bill_log_di
--
-- 当前保留：
-- 1. 手机号 -> 会员ID、当前手机号、注册时间
-- 2. 按会员ID查询捞币
-- 3. 按会员ID查询成长值
--
-- 已移除：
-- 消费门店、消费时间、消费账单号、消费pos账单号、消费桌号、账单金额、支付方式。
-- 原因：这些字段需要账单表或 POS 日志提供账单/pos_id 关联链路。

WITH input_mobile AS (
    SELECT '13030346662' AS search_mobile
    -- UNION ALL SELECT '138xxxxxxxx'
),
mbr_basic AS (
    SELECT
        i.search_mobile,
        b.mbr_id,
        ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS current_mobile,
        b.reg_time,
        MAX(b.ds) AS ds_max,
        b.mbr_status_name
    FROM input_mobile i
    LEFT JOIN cmdm.dim_mbr_basic b
        ON ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') = i.search_mobile
       AND b.ds = '20260603'
    GROUP BY
        i.search_mobile,
        b.mbr_id,
        ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt'),
        b.reg_time,
        b.mbr_status_name
),
score_detail AS (
    SELECT
        a.mbr_id,
        TO_CHAR(a.create_time, 'yyyyMMdd') AS score_ds,
        SUM(a.score_num) AS score_num
    FROM edw_prd.dwd_mbr_score_detail_df a
    JOIN mbr_basic m
        ON a.mbr_id = m.mbr_id
    WHERE a.ds = '20260603'
      AND m.mbr_id IS NOT NULL
      AND TO_CHAR(a.create_time, 'yyyyMMdd') >= '20250101'
    GROUP BY
        a.mbr_id,
        TO_CHAR(a.create_time, 'yyyyMMdd')
),
growth_detail AS (
    SELECT
        a.mbr_id,
        a.ds,
        SUM(IF(a.source_code = 138, 1, 0)) AS wed_growth_cnt,
        SUM(IF(a.source_code IN (7, 28, 34, 40, 51, 138, 145, 147, 148, 502), a.growth_num, 0)) AS non_store_growth_num,
        SUM(a.growth_num) AS growth_num
    FROM edw_prd.dwd_mbr_growth_detail_di a
    JOIN mbr_basic m
        ON a.mbr_id = m.mbr_id
    WHERE a.ds >= '20220101'
      AND m.mbr_id IS NOT NULL
      AND a.change_type = 1
    GROUP BY
        a.mbr_id,
        a.ds
),
activity_date AS (
    SELECT mbr_id, score_ds AS occur_ds
    FROM score_detail
    UNION
    SELECT mbr_id, ds AS occur_ds
    FROM growth_detail
)
SELECT
    m.search_mobile AS `查找手机号`,
    m.mbr_id AS `会员id`,
    m.current_mobile AS `当前关联手机号`,
    m.reg_time AS `注册时间`,
    m.mbr_status_name AS `会员状态`,
    d.occur_ds AS `发生日期`,
    s.score_num AS `捞币`,
    g.growth_num AS `成长值`,
    g.wed_growth_cnt AS `周三成长值次数`,
    g.non_store_growth_num AS `非门店成长值`
FROM mbr_basic m
LEFT JOIN activity_date d
    ON m.mbr_id = d.mbr_id
LEFT JOIN score_detail s
    ON d.mbr_id = s.mbr_id
   AND d.occur_ds = s.score_ds
LEFT JOIN growth_detail g
    ON d.mbr_id = g.mbr_id
   AND d.occur_ds = g.ds
ORDER BY
    m.search_mobile,
    m.mbr_id,
    d.occur_ds;
