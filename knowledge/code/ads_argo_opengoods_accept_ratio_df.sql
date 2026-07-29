--odps sql 
--********************************************************************--
--创建时间:2026-03-31 15:22:52
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




WITH params AS (
    SELECT
        TO_DATE('${today}', 'yyyymmdd') AS today_dt,
        DATEDIFF(
            TO_DATE('${today}', 'yyyymmdd'),
            TO_DATE('19700105', 'yyyymmdd'),
            'dd'
        ) AS diff_days
),

date_range_base AS (
    SELECT
        CASE
            -- 周一：取上周一
            WHEN diff_days - FLOOR(diff_days / 7) * 7 = 0
                THEN DATEADD(today_dt, -7, 'dd')

            -- 非周一：取本周一
            ELSE DATEADD(
                today_dt,
                0 - CAST(
                    diff_days - FLOOR(diff_days / 7) * 7
                    AS BIGINT
                ),
                'dd'
            )
        END AS start_dt,

        -- 昨天作为结束日期
        DATEADD(today_dt, -1, 'dd') AS end_dt
    FROM params
),

date_range AS (
    SELECT
        -- 原日期范围，方便核对
        TO_CHAR(start_dt, 'yyyymmdd') AS start_ds,
        TO_CHAR(end_dt, 'yyyymmdd') AS end_ds,

        -- 实际查询范围：开始日期和结束日期都减 2 天
        TO_CHAR(DATEADD(start_dt, -2, 'dd'), 'yyyymmdd') AS start_ds_minus_2,
        TO_CHAR(DATEADD(end_dt, -2, 'dd'), 'yyyymmdd') AS end_ds_minus_2
    FROM date_range_base
),

mid_store AS (
    SELECT
        store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
    GROUP BY store_name
),

base_tb AS (
    SELECT /*+ mapjoin(d) */
        sales_warning.adb_time AS 开货日期,
        sales_warning.area AS 区域名称,
        sales_warning.parent_category_id AS 品类编码,
        sales_warning.parent_category_name AS 品类名称,
        sales_warning.store_code AS 门店编码,
        sales_warning.store_name AS 门店名称,
        sales_warning.material_code AS 物料编码,
        sales_warning.material_name AS 物料名称,
        sales_warning.material_qty AS 物料预测销量,
        sales_warning.mat_qty AS 物料实际销量,
        sales_warning.dish_for_qty AS 菜品预测销量,
        sales_warning.dish_real_qty AS 菜品实际销量,
        sales_warning.ql_qty AS 销售物料数量,
        sales_warning.gq_qty AS 沽清物料数量,
        sales_warning.top2 AS 连续2天高估店品,
        sales_warning.low2 AS 连续2天低估店品,
        sales_warning.algo_yy AS 运营采纳量,
        sales_warning.algo_st AS 门店采纳量,
        sales_warning.yy_st AS 门店采纳运营,
        sales_warning.zs - sales_warning.yy_st AS 门店修改量,
        sales_warning.zs AS 推荐量,
        CASE
            WHEN m.store_name IS NOT NULL THEN '中台门店'
            ELSE '非中台门店'
        END AS store_type
    FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df sales_warning

    JOIN date_range d
      ON sales_warning.ds >= d.start_ds_minus_2
     AND sales_warning.ds <= d.end_ds_minus_2
     AND sales_warning.adb_time >= d.start_ds_minus_2
     AND sales_warning.adb_time <= d.end_ds_minus_2

    LEFT JOIN mid_store m
      ON sales_warning.store_name = m.store_name
),

accept_ratio AS (
    SELECT
        SUM(
            CASE
                WHEN store_type = '中台门店'
                    THEN 门店采纳运营
                ELSE 0
            END
        ) / NULLIF(
            SUM(
                CASE
                    WHEN store_type = '中台门店'
                        THEN 推荐量
                    ELSE 0
                END
            ),
            0
        ) AS mid_accept_ratio,

        SUM(
            CASE
                WHEN store_type = '非中台门店'
                    THEN 门店采纳运营
                ELSE 0
            END
        ) / NULLIF(
            SUM(
                CASE
                    WHEN store_type = '非中台门店'
                        THEN 推荐量
                    ELSE 0
                END
            ),
            0
        ) AS no_mid_accept_ratio
    FROM base_tb
    WHERE 品类名称 IN (
        '保鲜',
        '冷冻',
        '常温',
        '手作饮品类',
        '杂货',
        '日常杂货',
        '粮油干货',
        '果蔬',
        '火锅底料',
        '酒水'
    )
)

INSERT OVERWRITE TABLE argo_2.ads_argo_opengoods_accept_ratio_df PARTITION(ds='${bizdate}')
SELECT
    mid_accept_ratio,
    no_mid_accept_ratio
FROM accept_ratio;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_opengoods_accept_ratio_df(
-- 	mid_accept_ratio double COMMENT '中台门店采纳率',
-- 	 no_mid_accept_ratio double COMMENT '非中台门店采纳率'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_退货率');