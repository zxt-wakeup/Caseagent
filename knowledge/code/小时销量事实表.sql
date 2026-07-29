--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--odps sql 
--********************************************************************--
--创建时间:2026-06-22 19:53:07
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 小时销量事实表（业务日 08:00 ~ 次日 08:00）
-- 源表: udi.src_jxc_pos_pro_dish_list_detail_hi, cmdm.dim_itm_dish
-- 调度参数: ${bizdate} = 业务日 yyyymmdd
-- 验证建议:
--   1) SUM(sale_qty) 按 biz_date 应接近日销量
--   2) biz_hour in (0..7) 的 order_ds 应为 biz_date 的次日
--   3) cutoff=14 时 SUM(sale_qty WHERE biz_hour>=8 AND biz_hour<14) 应对齐偏差率表 today 段
--********************************************************************--

-- =============================================================================
-- DDL（临时查询 Step 1：先单独执行本段建表）
-- =============================================================================
-- DROP TABLE IF EXISTS argo_2_dev.dwd_jxc_dish_hour_sales_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_dish_hour_sales_di (
    shop_id                 STRING  COMMENT 'POS门店ID(pos_store_id)',
    store_code              STRING  COMMENT '门店编码',
    store_name              STRING  COMMENT '门店名称',
    dish_code               STRING  COMMENT '菜品编码',
    dish_unicode            STRING  COMMENT '菜品唯一编码',
    dish_name               STRING  COMMENT '菜品名称',
    biz_date                STRING  COMMENT '业务日yyyymmdd(08:00~次日08:00)',
    biz_hour                BIGINT  COMMENT '自然小时0~23',
    biz_hour_seq            BIGINT  COMMENT '业务日内小时序号:8->0,9->1,...,7->23',
    order_ds                STRING  COMMENT '订单自然日yyyymmdd',
    sale_qty                DOUBLE  COMMENT '小时销量(quantity汇总)',
    order_cnt               BIGINT  COMMENT '小时订单行数',
    table_cnt               BIGINT  COMMENT '小时涉及桌台数(distinct table_bill_id)',
    cum_sale_qty            DOUBLE  COMMENT '业务日内从8点到biz_hour累计销量(含当前小时)',
    is_observed             BIGINT  COMMENT '是否有观测销量: sale_qty>0 为1',
    etl_time                DATETIME COMMENT '写入时间'
)
COMMENT '进销存-菜品小时销量事实(业务日切分)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='Seq2Seq小时销量事实表')
LIFECYCLE 365
;

-- =============================================================================
-- INSERT
-- 临时查询注意:
--   1) 先把 ${bizdate} 手工替换成真实日期，如 20260614
--   2) 表建在哪个项目，INSERT 目标项目要一致（dev 测用 argo_2_dev）
--   3) 先执行上方 DDL 建表，再执行 INSERT
--   4) 首次验证建议用下方「调试 SELECT」代替 INSERT
-- =============================================================================
INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_dish_hour_sales_di PARTITION (ds = '${bizdate}')
WITH
valid_store AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        a.store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df a
    INNER JOIN argo_2.src_argo_mid_store_df b
        ON a.store_name = b.store_name
    WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
),
dish_dim AS (
    SELECT
        mdm_dish_id,
        store_name,
        dish_name,
        dish_code,
        dish_unicode
    FROM cmdm.dim_itm_dish
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
      AND dish_unicode IS NOT NULL
),
dish_detail_raw AS (
    SELECT
        a.id,
        a.shop_id,
        a.dish_name,
        a.quantity,
        a.table_bill_id,
        HOUR(FROM_UNIXTIME(CAST(a.order_time / 1000 AS BIGINT))) AS order_hour,
        TO_CHAR(FROM_UNIXTIME(CAST(a.order_time / 1000 AS BIGINT)), 'yyyymmdd') AS order_ds,
        CASE
            WHEN a.dish_type IN (1, 3) THEN CONCAT(TRIM(a.dish_standard_id), '-', TRIM(a.dish_id), '-', TRIM(a.shop_id))
            WHEN a.dish_type = 4 THEN CONCAT(TRIM(a.dish_id), '-', TRIM(a.shop_id))
            ELSE ''
        END AS stand_id
    FROM udi.src_jxc_pos_pro_dish_list_detail_hi a
    INNER JOIN valid_store vs
        ON a.shop_id = vs.pos_store_id
    WHERE a.hs >= CONCAT('${bizdate}', '08')
      AND a.hs < CONCAT(
            TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 1, 'dd'), 'yyyymmdd'),
            '08'
          )
    GROUP BY
        a.id,
        a.shop_id,
        a.dish_name,
        a.quantity,
        a.order_time,
        a.dish_type,
        a.table_bill_id,
        a.dish_id,
        a.dish_standard_id
),
dish_detail_enriched AS (
    SELECT
        r.shop_id,
        vs.store_code,
        vs.store_name,
        d.dish_code,
        d.dish_unicode,
        d.dish_name,
        r.quantity,
        r.table_bill_id,
        r.order_hour,
        r.order_ds,
        CASE
            WHEN r.order_hour < 8 THEN TO_CHAR(DATEADD(TO_DATE(r.order_ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
            ELSE r.order_ds
        END AS biz_date,
        r.order_hour AS biz_hour
    FROM dish_detail_raw r
    INNER JOIN valid_store vs
        ON r.shop_id = vs.pos_store_id
    INNER JOIN dish_dim d
        ON r.stand_id = d.mdm_dish_id
    WHERE r.stand_id <> ''
),
hour_sales AS (
    SELECT
        shop_id,
        store_code,
        store_name,
        dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,
        biz_date,
        biz_hour,
        MAX(order_ds) AS order_ds,
        SUM(quantity) AS sale_qty,
        COUNT(1) AS order_cnt,
        COUNT(DISTINCT table_bill_id) AS table_cnt
    FROM dish_detail_enriched
    WHERE biz_date = '${bizdate}'
    GROUP BY
        shop_id,
        store_code,
        store_name,
        dish_code,
        dish_unicode,
        biz_date,
        biz_hour
),
hour_sales_with_seq AS (
    SELECT
        *,
        CASE
            WHEN biz_hour >= 8 THEN biz_hour - 8
            ELSE biz_hour + 16
        END AS biz_hour_seq
    FROM hour_sales
),
hour_sales_cum AS (
    SELECT
        *,
        SUM(sale_qty) OVER (
            PARTITION BY shop_id, dish_unicode, biz_date
            ORDER BY biz_hour_seq
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_sale_qty
    FROM hour_sales_with_seq
)
SELECT
    shop_id,
    store_code,
    store_name,
    dish_code,
    dish_unicode,
    dish_name,
    biz_date,
    biz_hour,
    biz_hour_seq,
    order_ds,
    sale_qty,
    order_cnt,
    table_cnt,
    cum_sale_qty,
    IF(sale_qty > 0, 1, 0) AS is_observed,
    GETDATE() AS etl_time
FROM hour_sales_cum
;

-- =============================================================================
-- 验证 SQL（手工执行）
-- =============================================================================
-- -- 1) 业务日总销量 vs 小时汇总
-- SELECT
--     biz_date,
--     SUM(sale_qty) AS hour_sum_qty,
--     COUNT(DISTINCT dish_unicode) AS dish_cnt,
--     COUNT(DISTINCT biz_hour) AS hour_cnt
-- FROM argo_2_dev.dwd_jxc_dish_hour_sales_di
-- WHERE ds = '${bizdate}'
-- GROUP BY biz_date;
--
-- -- 2) 凌晨段应落在次日自然日
-- SELECT biz_hour, order_ds, COUNT(1) AS row_cnt, SUM(sale_qty) AS qty
-- FROM argo_2_dev.dwd_jxc_dish_hour_sales_di
-- WHERE ds = '${bizdate}' AND biz_hour < 8
-- GROUP BY biz_hour, order_ds
-- ORDER BY biz_hour, order_ds;
--
-- -- 3) cutoff=14 输入窗口销量抽检
-- SELECT
--     store_code,
--     dish_unicode,
--     SUM(IF(biz_hour >= 8 AND biz_hour < 14, sale_qty, 0)) AS input_qty_8_14,
--     SUM(IF(biz_hour >= 14 OR biz_hour < 8, sale_qty, 0)) AS output_qty_14_next8
-- FROM argo_2_dev.dwd_jxc_dish_hour_sales_di
-- WHERE ds = '${bizdate}'
-- GROUP BY store_code, dish_unicode
-- LIMIT 20;

-- =============================================================================
-- 调试 SELECT（临时查询推荐先跑这个，不写表）
-- 用法: 全局替换 ${bizdate} -> 20260614，去掉 INSERT 只保留 WITH...SELECT
-- =============================================================================
-- WITH ... (同上) ...
-- SELECT * FROM hour_sales_cum LIMIT 100;
