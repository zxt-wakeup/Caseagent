--odps sql 
--********************************************************************--
--创建时间:2026-04-23 13:50:21
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- set odps.sql.type.system.odps2 = true;
-- CREATE TABLE IF NOT EXISTS dwd_dish_hour_forecast_df(
-- 	pos_store_id STRING COMMENT 'POS系统门店ID，门店唯一标识',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 busi_date STRING COMMENT '营业日期',
-- 	 forecast_date STRING COMMENT '预测生成日期',
-- 	 date_type INT COMMENT '日期类型，如工作日、周末、节假日',
-- 	 dish_unicode STRING COMMENT '菜品唯一编码',
-- 	 hh INT COMMENT '小时，取值范围通常为0-23',
-- 	 hour_sale_cnt BIGINT COMMENT '小时预测销量',
-- 	 day_sale_cnt BIGINT COMMENT '全天预测销量',
-- 	 hour_sale_ratio DOUBLE COMMENT '小时销量占全天销量比例',
-- 	 dish_type_parent_code STRING COMMENT '菜品一级分类编码',
-- 	 dish_type_parent_name STRING COMMENT '菜品一级分类名称',
-- 	 dish_type_children_code STRING COMMENT '菜品二级分类编码',
-- 	 dish_type_children_name STRING COMMENT '菜品二级分类名称',
-- 	 hour_forecast_qty_raw DOUBLE COMMENT '小时预测销量原始小数值',
-- 	 history_hour_sale_cnt BIGINT COMMENT '历史小时销量',
-- 	 history_day_sale_cnt BIGINT COMMENT '历史全天销量',
-- 	 ratio_source STRING COMMENT '小时占比来源，dish_ratio菜品占比，table_ratio桌数占比'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品小时预测表');
-- ALTER TABLE argo_2.dwd_dish_hour_forecast_df
-- ADD COLUMNS (
--     hour_forecast_qty_raw DOUBLE COMMENT '小时预测销量原始小数值',
--     history_hour_sale_cnt BIGINT COMMENT '历史小时销量',
--     history_day_sale_cnt BIGINT COMMENT '历史全天销量',
--     ratio_source STRING COMMENT '小时占比来源，dish_ratio菜品占比，table_ratio桌数占比'
-- );
-- ALTER TABLE argo_2_dev.dwd_dish_hour_forecast_df
-- ADD COLUMNS (
--     category_name DOUBLE COMMENT '后台类别'
-- );
--
-- DROP TABLE IF EXISTS argo_2_dev.dwd_dish_hour_forecast_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_dish_hour_forecast_df(
-- 	pos_store_id STRING COMMENT 'POS系统门店ID，门店唯一标识',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 busi_date STRING COMMENT '营业日期',
-- 	 forecast_date STRING COMMENT '预测生成日期',
-- 	 date_type INT COMMENT '日期类型，如工作日、周末、节假日',
-- 	 dish_unicode STRING COMMENT '菜品唯一编码',
-- 	 hh INT COMMENT '小时，取值范围通常为0-23',
-- 	 hour_sale_cnt BIGINT COMMENT '小时预测销量',
-- 	 day_sale_cnt BIGINT COMMENT '全天预测销量',
-- 	 hour_sale_ratio DOUBLE COMMENT '小时销量占全天销量比例',
-- 	 dish_type_parent_code STRING COMMENT '菜品一级分类编码',
-- 	 dish_type_parent_name STRING COMMENT '菜品一级分类名称',
-- 	 dish_type_children_code STRING COMMENT '菜品二级分类编码',
-- 	 dish_type_children_name STRING COMMENT '菜品二级分类名称',
-- 	 hour_forecast_qty_raw DOUBLE COMMENT '小时预测销量原始小数值',
-- 	 history_hour_sale_cnt BIGINT COMMENT '历史小时销量',
-- 	 history_day_sale_cnt BIGINT COMMENT '历史全天销量',
-- 	 ratio_source STRING COMMENT '小时占比来源，dish_ratio菜品占比，table_ratio桌数占比',
-- 	 category_name STRING COMMENT '后台类别'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品小时预测表');

INSERT OVERWRITE TABLE argo_2.dwd_dish_hour_forecast_df PARTITION (ds = ${bizdate})
WITH jq AS 
(
    SELECT  REPLACE(SUBSTR(use_date,1,10),'-','') AS adb_time
    FROM    alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE   ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    AND     (
                (
                            date_attribute = '1'
                            AND     rest_day_status = '2'
                )
                OR      NVL(REPLACE(festival_holiday,'\N',''),'') <> ''
    )
)
,dish_day_aggregate AS 
(
    SELECT  ds
            ,store_code
            ,REPLACE(dish_unicode,'pg_','') AS dish_unicode
            ,forecast_date
            ,SUM(forecast_qty) AS forecast_qty
    FROM    alg_prd.dws_forecast_dish_sale_result_di
    WHERE   ds = ${bizdate}
    AND     forecast_date = ${tomorrow}
    GROUP BY ds
             ,store_code
             ,REPLACE(dish_unicode,'pg_','')
             ,forecast_date
)
,dish_day_aggregate_type AS 
(
    SELECT  ds
            ,store_code
            ,dish_unicode
            ,forecast_date
            ,forecast_qty
            ,CASE   WHEN forecast_date NOT IN (
                                SELECT  adb_time
                                FROM    jq
                            )  AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (
                                SELECT  adb_time
                                FROM    jq
                            )  THEN 1
                    WHEN forecast_date NOT IN (
                                SELECT  adb_time
                                FROM    jq
                            )  AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (
                                SELECT  adb_time
                                FROM    jq
                            )  THEN 2
                    WHEN forecast_date IN (
                                SELECT  adb_time
                                FROM    jq
                            )  AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (
                                SELECT  adb_time
                                FROM    jq
                            )  THEN 3
                    WHEN forecast_date IN (
                                SELECT  adb_time
                                FROM    jq
                            )  AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (
                                SELECT  adb_time
                                FROM    jq
                            )  THEN 4
                    ELSE NULL
            END AS date_type
    FROM    dish_day_aggregate
)
,dish_day_aggregate_type_addc AS 
(
    SELECT  a.ds
            ,a.store_code
            ,a.dish_unicode
            ,a.forecast_date
            ,CAST(ROUND(a.forecast_qty) AS BIGINT) AS forecast_qty
            ,a.date_type
            ,COALESCE(t2.pos_store_id,t3.pos_store_id) AS pos_store_id
    FROM    dish_day_aggregate_type a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df t2
    ON      a.store_code = t2.store_code
    AND     t2.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df t3
    ON      a.store_code = t3.store_old_code
    AND     t3.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY a.ds
             ,a.store_code
             ,a.dish_unicode
             ,a.forecast_date
             ,a.forecast_qty
             ,a.date_type
             ,COALESCE(t2.pos_store_id,t3.pos_store_id)
)
,proportion AS 
(
    SELECT  store_code
            ,date_type
            ,dish_unicode
            ,hh
            ,MAX(pos_store_id) AS pos_store_id
            ,MAX(hour_sale_cnt) AS hour_sale_cnt
            ,MAX(day_sale_cnt) AS day_sale_cnt
            ,MAX(hour_sale_ratio) AS hour_sale_ratio
            ,MAX(dish_type_parent_code) AS dish_type_parent_code
            ,MAX(dish_type_parent_name) AS dish_type_parent_name
            ,MAX(dish_type_children_code) AS dish_type_children_code
            ,MAX(dish_type_children_name) AS dish_type_children_name
    FROM    argo_2.dwd_dish_hour_proportion_df
    WHERE   ds = ${bizdate}
    GROUP BY store_code
             ,date_type
             ,dish_unicode
             ,hh
)
,proportion_hood AS 
(
    SELECT  store_code
            ,shop_id
            ,store_name
            ,CAST(SUBSTR(open_time,1,2) AS INT) AS hh
            ,date_type_1 / 100 AS date_type_1
            ,date_type_2 / 100 AS date_type_2
            ,date_type_3 / 100 AS date_type_3
            ,date_type_4 / 100 AS date_type_4
            ,ds
    FROM    argo_2.ads_alg_table_hour_df
    WHERE   ds = ${bizdate}
)
,result_data AS 
(
    SELECT  COALESCE(p.pos_store_id,d.pos_store_id) AS pos_store_id
            ,d.store_code
            ,d.forecast_date
            ,d.date_type
            ,d.dish_unicode
            ,COALESCE(p.hh,ph.hh) AS hh
            ,d.forecast_qty AS day_forecast_qty
            ,CASE   WHEN p.hour_sale_ratio IS NOT NULL THEN p.hour_sale_ratio
                    WHEN d.date_type = 1 THEN NVL(ph.date_type_1,0)
                    WHEN d.date_type = 2 THEN NVL(ph.date_type_2,0)
                    WHEN d.date_type = 3 THEN NVL(ph.date_type_3,0)
                    WHEN d.date_type = 4 THEN NVL(ph.date_type_4,0)
                    ELSE 0
            END AS hour_sale_ratio
            ,d.forecast_qty * CASE   WHEN p.hour_sale_ratio IS NOT NULL THEN p.hour_sale_ratio
                    WHEN d.date_type = 1 THEN NVL(ph.date_type_1,0)
                    WHEN d.date_type = 2 THEN NVL(ph.date_type_2,0)
                    WHEN d.date_type = 3 THEN NVL(ph.date_type_3,0)
                    WHEN d.date_type = 4 THEN NVL(ph.date_type_4,0)
                    ELSE 0
            END AS hour_forecast_qty
            ,NVL(p.hour_sale_cnt,0) AS history_hour_sale_cnt
            ,NVL(p.day_sale_cnt,0) AS history_day_sale_cnt
            ,p.dish_type_parent_code
            ,p.dish_type_parent_name
            ,p.dish_type_children_code
            ,p.dish_type_children_name
            ,CASE   WHEN p.hour_sale_ratio IS NOT NULL THEN 'dish_ratio'
                    ELSE 'table_ratio'
            END AS ratio_source
            ,d.ds
    FROM    dish_day_aggregate_type_addc d
    LEFT JOIN proportion p
    ON      d.store_code = p.store_code
    AND     d.dish_unicode = p.dish_unicode
    AND     d.date_type = p.date_type
    LEFT JOIN proportion_hood ph
    ON      d.store_code = ph.store_code
    AND     p.hour_sale_ratio IS NULL
)
,round_data AS 
(
    SELECT  *
            ,CAST(FLOOR(hour_forecast_qty) AS BIGINT) AS hour_forecast_qty_floor
            ,hour_forecast_qty - FLOOR(hour_forecast_qty) AS decimal_part
            ,CAST(ROUND(day_forecast_qty) AS BIGINT) AS day_forecast_qty_int
    FROM    result_data
    WHERE   hh IS NOT NULL
)
,round_rank_data AS 
(
    SELECT  *
            ,SUM(hour_forecast_qty_floor) OVER (PARTITION BY store_code,forecast_date,date_type,dish_unicode ) AS floor_sum_qty
            ,ROW_NUMBER() OVER (PARTITION BY store_code,forecast_date,date_type,dish_unicode ORDER BY decimal_part DESC,hh ASC ) AS decimal_rank
    FROM    round_data
)
,dish_imf AS 
(
    SELECT  dish_unicode
            ,MAX(dish_type_parent_code) AS dish_type_parent_code
            ,MAX(dish_type_parent_name) AS dish_type_parent_name
            ,MAX(dish_type_children_code) AS dish_type_children_code
            ,MAX(dish_type_children_name) AS dish_type_children_name
            ,max(dish_code) as dish_code
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     dish_unicode IS NOT NULL
    GROUP BY dish_unicode
),
category as (
    SELECT
  dish_code,
  max(category_name) as category_name
 FROM alg_prd.dwd_dish_basck_classify_df
 WHERE ds = ${bizdate} 
GROUP BY   dish_code
)
SELECT  pos_store_id
        ,store_code
        ,forecast_date AS busi_date -- 营业日期，即预测目标日期
        ,forecast_date -- 预测生成日期
        ,date_type
        ,a.dish_unicode
        ,hh
        ,CASE   WHEN decimal_rank <= day_forecast_qty_int - floor_sum_qty THEN hour_forecast_qty_floor + 1
                ELSE hour_forecast_qty_floor
        END AS hour_sale_cnt
        ,day_forecast_qty_int AS day_sale_cnt
        ,hour_sale_ratio
        ,COALESCE(a.dish_type_parent_code,b.dish_type_parent_code) AS dish_type_parent_code
        ,COALESCE(a.dish_type_parent_name,b.dish_type_parent_name) AS dish_type_parent_name
        ,COALESCE(a.dish_type_children_code,b.dish_type_children_code) AS dish_type_children_code
        ,COALESCE(a.dish_type_children_name,b.dish_type_children_name) AS dish_type_children_name
        ,hour_forecast_qty AS hour_forecast_qty_raw
        ,history_hour_sale_cnt
        ,history_day_sale_cnt
        ,ratio_source
        ,c.category_name
FROM    round_rank_data a
LEFT JOIN dish_imf b
ON      a.dish_unicode = b.dish_unicode
left join category c
on b.dish_code = c.dish_code
ORDER BY store_code,a.dish_unicode,forecast_date,hh
;
---

--  ---

-- SELECT
--   pos_store_id,
--   store_code,
--   busi_date,
--   forecast_date,
--   date_type,
--   dish_unicode,
--   hh,
--   hour_sale_cnt,
--   day_sale_cnt,
--   hour_sale_ratio,
--   dish_type_parent_code,
--   dish_type_parent_name,
--   dish_type_children_code,
--   dish_type_children_name,
--   category_name
--  FROM argo_2.dwd_dish_hour_forecast_df
--  WHERE ds = ${bizdate} and category_name is not null
-- AND store_code = '100656';

-- ---
-- SELECT
--     dish_type_parent_name,
--   dish_type_children_name
--  FROM cmdm.dim_itm_dish
--  WHERE ds = '20260506'
--  GROUP BY dish_type_parent_name,dish_type_children_name;
-- 
SELECT 
 category_name
 FROM alg_prd.dwd_dish_basck_classify_df
 WHERE ds = ${bizdate} 
GROUP BY   category_name;

---
SELECT
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name

 FROM cmdm.dim_itm_dish
 WHERE ds = '20260507'
 GROUP BY   dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name;