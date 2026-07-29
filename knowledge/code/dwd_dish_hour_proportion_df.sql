--odps sql 
--********************************************************************--

--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- set odps.sql.type.system.odps2 = true;
-- CREATE TABLE IF NOT EXISTS argo_2.dwd_dish_hour_proportion_df(
--     pos_store_id STRING COMMENT 'POS系统门店ID，门店唯一标识',
--     store_code STRING COMMENT '门店编码',
--     date_type INT COMMENT '日期类型，如工作日、周末、节假日',
--     dish_unicode STRING COMMENT '菜品唯一编码',
--     hh INT COMMENT '小时，取值范围通常为0-23',
--     hour_sale_cnt BIGINT COMMENT '历史小时销',
--     day_sale_cnt BIGINT COMMENT '历史全天销量',
--     hour_sale_ratio DOUBLE COMMENT '小时销量占全天销量比例',
--     dish_type_parent_code STRING COMMENT '菜品一级分类编码',
--     dish_type_parent_name STRING COMMENT '菜品一级分类名称',
--     dish_type_children_code STRING COMMENT '菜品二级分类编码',
--     dish_type_children_name STRING COMMENT '菜品二级分类名称'
-- )
-- COMMENT '菜品小时占比表'
-- PARTITIONED BY (
--     ds STRING COMMENT '分区日期'
-- )
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='菜品小时占比表');
-- 未来七天预测
INSERT OVERWRITE TABLE argo_2.dwd_dish_hour_proportion_df PARTITION(ds=${bizdate})
WITH jq AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS adb_time
    FROM alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
      AND (
            (date_attribute = '1' AND rest_day_status = '2')
            OR NVL(REPLACE(festival_holiday,'\N',''),'') <> ''
          )
),

dish_dim AS (
    SELECT
        mdm_dish_id,
        dish_unicode,
        store_name,
        CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate,
        dish_type_parent_code,
        dish_type_parent_name,
        dish_type_children_code,
        dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = ${bizdate}
      AND is_sale = 'Y'
      AND is_delete = 'N'
),

dish_imf AS (
    SELECT
        dish_unicode,
        MAX(dish_type_parent_code) AS dish_type_parent_code,
        MAX(dish_type_parent_name) AS dish_type_parent_name,
        MAX(dish_type_children_code) AS dish_type_children_code,
        MAX(dish_type_children_name) AS dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = ${bizdate}
      AND is_sale = 'Y'
      AND is_delete = 'N'
      AND dish_unicode IS NOT NULL
    GROUP BY dish_unicode
)
,
base_data AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        REPLACE(a.busi_date,'-','') AS busi_date,
        c.dish_unicode,
        CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh,
        NVL(a.quantity,1) AS sale_cnt
    FROM edw_prd.dwd_trd_order_di AS a
    LEFT JOIN dish_dim c
        ON a.dish_connect_stan_id = c.mdm_dish_id
    WHERE a.ds >= ${bizdate_14}
      AND (a.is_combo_detail IS NULL OR a.is_combo_detail = 'N')
      AND a.dish_type IN ('1', '3', '4')
      AND a.order_dish_time_ex IS NOT NULL
      AND c.dish_unicode IS NOT NULL
),

base_with_type AS (
    SELECT
        pos_store_id,
        store_code,
        busi_date,
        CASE
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1

            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2

            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3

            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4

            ELSE NULL
        END AS date_type,
        dish_unicode,
        hh,
        sale_cnt
    FROM base_data
    WHERE REPLACE(CAST(DATE_SUB(TO_DATE(busi_date, 'yyyymmdd'), -7) AS STRING), '-', '') <= ${today_1}
),

hour_dim AS (
    SELECT 0 AS hh, '1' AS tag UNION ALL
    SELECT 1 AS hh, '1' AS tag UNION ALL
    SELECT 2 AS hh, '1' AS tag UNION ALL
    SELECT 3 AS hh, '1' AS tag UNION ALL
    SELECT 4 AS hh, '1' AS tag UNION ALL
    SELECT 5 AS hh, '1' AS tag UNION ALL
    SELECT 6 AS hh, '1' AS tag UNION ALL
    SELECT 7 AS hh, '1' AS tag UNION ALL
    SELECT 8 AS hh, '1' AS tag UNION ALL
    SELECT 9 AS hh, '1' AS tag UNION ALL
    SELECT 10 AS hh, '1' AS tag UNION ALL
    SELECT 11 AS hh, '1' AS tag UNION ALL
    SELECT 12 AS hh, '1' AS tag UNION ALL
    SELECT 13 AS hh, '1' AS tag UNION ALL
    SELECT 14 AS hh, '1' AS tag UNION ALL
    SELECT 15 AS hh, '1' AS tag UNION ALL
    SELECT 16 AS hh, '1' AS tag UNION ALL
    SELECT 17 AS hh, '1' AS tag UNION ALL
    SELECT 18 AS hh, '1' AS tag UNION ALL
    SELECT 19 AS hh, '1' AS tag UNION ALL
    SELECT 20 AS hh, '1' AS tag UNION ALL
    SELECT 21 AS hh, '1' AS tag UNION ALL
    SELECT 22 AS hh, '1' AS tag UNION ALL
    SELECT 23 AS hh, '1' AS tag
),

base_key AS (
    SELECT DISTINCT
        pos_store_id,
        store_code,
        date_type,
        dish_unicode,
        '1' AS tag
    FROM base_with_type
    WHERE date_type IS NOT NULL
),

hour_agg AS (
    SELECT
        pos_store_id,
        store_code,
        date_type,
        dish_unicode,
        hh,
        SUM(sale_cnt) AS hour_sale_cnt
    FROM base_with_type
    WHERE date_type IS NOT NULL
    GROUP BY
        pos_store_id,
        store_code,
        date_type,
        dish_unicode,
        hh
),

full_hour_data AS (
    SELECT
        k.pos_store_id,
        k.store_code,
        k.date_type,
        k.dish_unicode,
        h.hh,
        NVL(a.hour_sale_cnt, 0) AS hour_sale_cnt
    FROM base_key k
    JOIN hour_dim h
      ON k.tag = h.tag
    LEFT JOIN hour_agg a
        ON k.pos_store_id = a.pos_store_id
       AND k.store_code = a.store_code
       AND k.date_type = a.date_type
       AND k.dish_unicode = a.dish_unicode
       AND h.hh = a.hh
)

SELECT
    a.pos_store_id,
    a.store_code,
    a.date_type,
    a.dish_unicode,
    a.hh,
    a.hour_sale_cnt,

    SUM(a.hour_sale_cnt) OVER (
        PARTITION BY
            a.pos_store_id,
            a.store_code,
            a.date_type,
            a.dish_unicode
    ) AS total_sale_cnt,

    CASE
        WHEN SUM(a.hour_sale_cnt) OVER (
            PARTITION BY
                a.pos_store_id,
                a.store_code,
                a.date_type,
                a.dish_unicode
        ) > 0
        THEN a.hour_sale_cnt * 1.0
           / SUM(a.hour_sale_cnt) OVER (
                PARTITION BY
                    a.pos_store_id,
                    a.store_code,
                    a.date_type,
                    a.dish_unicode
             )
        ELSE 0
    END AS hour_sale_ratio,

    b.dish_type_parent_code,
    b.dish_type_parent_name,
    b.dish_type_children_code,
    b.dish_type_children_name

FROM full_hour_data a
LEFT JOIN dish_imf b
    ON a.dish_unicode = b.dish_unicode

ORDER BY
    a.store_code,
    a.date_type,
    a.dish_unicode,
    a.hh,
    b.dish_type_parent_code,
    b.dish_type_parent_name,
    b.dish_type_children_code,
    b.dish_type_children_name
;


-- --- 
-- SELECT
--   pos_store_id,
--   store_code,
--   date_type,
--   dish_unicode,
--   hh,
--   COUNT(1) as c1
--  FROM argo_2.dwd_dish_hour_proportion_df
--  WHERE ds = '20260505'
--  GROUP BY   pos_store_id,
--   store_code,
--   date_type,
--   dish_unicode,
--   hh   HAVING COUNT(1)>1;

-- ---
-- SELECT
--  *
--  FROM argo_2.dwd_dish_hour_proportion_df
--  WHERE ds = '20260505' 
--  and store_code = '110616' and date_type = 1 and dish_unicode='1009126' and hh=12;