--@exclude_input=alg_prd.ods_forecast_sale_table_basedata_di
--@exclude_input=alg_prd.ods_forecast_dish_sale_statistics_fix_di
--@exclude_input=alg_prd.dwd_urgent_history_df
--@exclude_input=uds.ads_itm_dish_rate_detail_di
--@exclude_input=alg_prd.ods_store_poi_features_df
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--odps sql 
--********************************************************************--
--创建时间:2026-04-29 21:09:45
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- drop table if exists argo_2.dwd_forecast_dish_feature_newa_di;
-- set odps.sql.type.system.odps2 = true;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_forecast_dish_feature_newa_di(
--     store_code STRING COMMENT '门店编码',
--     area_city_id STRING COMMENT '城市区域ID',
--     area_level STRING COMMENT '区域等级',
--     pro_id STRING COMMENT '省份/区域ID',
--     mj STRING COMMENT '门店面积/门店属性',
--     dish_type_children_code STRING COMMENT '菜品子类编码',
--     day_of_week STRING COMMENT '星期',
--     bizdate string COMMENT '业务日期',
--     day_weather_code STRING COMMENT '白天天气编码',
--     day_air_temperature STRING COMMENT '白天气温',
--     night_weather_code STRING COMMENT '夜间天气编码',
--     night_air_temperature STRING COMMENT '夜间气温',
--     num_residence STRING COMMENT '住宅数量',
--     num_school INT COMMENT '学校数量',
--     num_shopping INT COMMENT '商圈/购物场所数量',
--     num_catering INT COMMENT '餐饮场所数量',
--     num_sights INT COMMENT '景点数量',
--     dish_unicode STRING COMMENT '菜品唯一编码',
--     sale_quantity BIGINT COMMENT '销售数量',
--     revise_quantity STRING COMMENT '修正销量/模型预测目标',
--     baseline_forecast_qty STRING COMMENT '基线预测销量',
--     dish_type_parent_code STRING COMMENT '菜品父类编码',
--     dish_price DECIMAL(38,18) COMMENT '菜品价格',
--     dish_type STRING COMMENT '菜品类型',
--     dish_code STRING COMMENT '菜品编码'
-- )
-- PARTITIONED BY (ds STRING COMMENT '业务日期')
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='菜品销量预测特征表')
-- LIFECYCLE 90
-- ;
-- drop table if exists uat.tangshi_single_linshi_0413_abc;
-- create table  if not EXISTS  uat.tangshi_single_linshi_0413_abc lifecycle 3 as 
INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_feature_newa_di PARTITION(ds=${bizdate})

WITH profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        dish_type_parent_name,
        standard_name,
        actual_cost_price AS profit
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds >= ${month1}
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
    --   AND dish_type_parent_name <> '外卖'
    --   AND actual_sale_price_ti / actual_cost_price < 10
),

profit_std AS (
    -- 门店 + 菜品 + 规格 的整份成本
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品 的整份成本兜底
    SELECT
        store_name,
        dish_code,
        dish_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name
),

sale AS (
    SELECT
        shop_name,
        dish_code,
        dish_name,
        standard_name,
        pay_quantity,
        pay_money,
        REPLACE(SUBSTR(busi_date, 1, 10), '-', '') AS busi_date
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >= '${today-30}'
      AND dish_name NOT LIKE '%自选料台%'
      AND pay_money > 0
      AND dish_parent_class <> '套餐'
)
,base as (
SELECT
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date,
    SUM(s.pay_quantity) AS pay_quantity,
    SUM(s.pay_money) AS pay_money,

    -- 命中规格取整份成本；规格未命中则按门店菜品取半份成本
    AVG(
        CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE NULL
        END
    ) AS unit_cost,

    SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS total_cost,

    SUM(s.pay_money) - SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS pay_money_30d

FROM sale s
LEFT JOIN profit_std ps
    ON s.shop_name = ps.store_name
   AND s.dish_code = ps.dish_code
   AND s.standard_name = ps.standard_name
LEFT JOIN profit_dish pd
    ON s.shop_name = pd.store_name
   AND s.dish_code = pd.dish_code
GROUP BY
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date
)
,base1 as (
      SELECT
    --shop_name,
    dish_code,
    SUM(pay_money_30d) AS pay_money_30d
  FROM base
  where pay_money_30d>0
  GROUP BY
    --shop_name,
    dish_code
)
,
ordered AS (
  SELECT
    dish_code,
    pay_money_30d,
    SUM(pay_money_30d) OVER () AS total_pay_money,
    SUM(pay_money_30d) OVER (
      ORDER BY pay_money_30d DESC, dish_code
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_pay_money
  FROM base1
  WHERE pay_money_30d > 0
)
,
tangshi_single_linshi_0413_abc as (
SELECT
  --shop_name,
  dish_code,
  pay_money_30d,
  total_pay_money,
  cum_pay_money,
  cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) AS cum_pct,
  CASE
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.25 THEN 'A'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.5 THEN 'B'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.75 THEN 'C'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.8 THEN 'D'
    ELSE 'E'
  END AS abc_band
FROM ordered),
dish_imf AS (
      SELECT  
            store_code
            ,dish_type_children_code
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     dish_unicode IS NOT NULL
    GROUP BY dish_type_children_code,store_code)
,

 base_feature_data AS (
    -- 基础特征主表：门店、城市、菜品分类、天气、POI
    SELECT distinct
             a.store_code,
            a.area_city_id,
            CASE   WHEN a.area_level = '一线城市' THEN 'a'
                   WHEN a.area_level = '新一线城市' THEN 'b'
                   WHEN a.area_level = '二线城市' THEN 'c'
                   WHEN a.area_level = '三线城市' THEN 'd'
                   WHEN a.area_level = '四线城市' THEN 'e'
                   WHEN a.area_level = '五线城市' THEN 'f'
                   ELSE '0'
            END AS area_level,
            a.pro_id,
            a.mj,
            dish_im.dish_type_children_code,
            a.day_of_week,
            a.adb_time AS ds,
            w.day_weather_code,
            w.day_air_temperature,
            w.night_weather_code,
            w.night_air_temperature,
            p.num_residence,
            p.num_school,
            p.num_shopping,
            p.num_catering,
            p.num_sights
    FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
    LEFT JOIN (
        -- 天气特征
        SELECT  store_code,
                areacode,
                CASE   WHEN day_weather = '雾' THEN '18'
                       WHEN day_weather = '大雨' THEN '09'
                       WHEN day_weather = '中雨' THEN '08'
                       WHEN day_weather = '大暴雨' THEN '11'
                       WHEN day_weather = '阵雨' THEN '03'
                       WHEN day_weather = '多云' THEN '01'
                       WHEN day_weather = '晴' THEN '00'
                       WHEN day_weather = '小雨' THEN '07'
                       WHEN day_weather = '阴' THEN '02'
                       WHEN day_weather = '暴雨' THEN '10'
                       WHEN day_weather = '雷阵雨' THEN '04'
                       ELSE day_weather_code
                END AS day_weather_code,
                day_air_temperature,
                CASE   WHEN night_weather = '雾' THEN '18'
                       WHEN night_weather = '大雨' THEN '09'
                       WHEN night_weather = '中雨' THEN '08'
                       WHEN night_weather = '大暴雨' THEN '11'
                       WHEN night_weather = '阵雨' THEN '03'
                       WHEN night_weather = '多云' THEN '01'
                       WHEN night_weather = '晴' THEN '00'
                       WHEN night_weather = '小雨' THEN '07'
                       WHEN night_weather = '阴' THEN '02'
                       WHEN night_weather = '暴雨' THEN '10'
                       WHEN night_weather = '雷阵雨' THEN '04'
                       ELSE night_weather_code
                END AS night_weather_code,
                night_air_temperature,
                ds
        FROM alg_prd.ods_future_weather_week_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) w
        ON a.store_code = w.store_code
       AND a.ds = w.ds
    LEFT JOIN (
        -- 门店周边 POI 特征
        SELECT  store_code,
                NVL(num_residence, 0) AS num_residence,
                IF(NVL(num_school, 0) >= 1, 1, 0) AS num_school,
                IF(NVL(num_shopping, 0) >= 1, 1, 0) AS num_shopping,
                CASE   WHEN NVL(num_catering, 0) > 0  AND NVL(num_catering, 0) <= 5  THEN 1
                       WHEN NVL(num_catering, 0) > 5  AND NVL(num_catering, 0) <= 10 THEN 2
                       WHEN NVL(num_catering, 0) > 10 AND NVL(num_catering, 0) <= 15 THEN 3
                       WHEN NVL(num_catering, 0) > 15 AND NVL(num_catering, 0) <= 20 THEN 4
                       WHEN NVL(num_catering, 0) > 20 AND NVL(num_catering, 0) <= 25 THEN 5
                       WHEN NVL(num_catering, 0) > 25 AND NVL(num_catering, 0) <= 30 THEN 6
                       WHEN NVL(num_catering, 0) > 30 AND NVL(num_catering, 0) <= 35 THEN 7
                       WHEN NVL(num_catering, 0) > 35 AND NVL(num_catering, 0) <= 40 THEN 8
                       WHEN NVL(num_catering, 0) > 40 AND NVL(num_catering, 0) <= 45 THEN 9
                       ELSE 0
                END AS num_catering,
                CASE   WHEN NVL(num_sights, 0) = 0 THEN 0
                       WHEN NVL(num_sights, 0) = 1 THEN 1
                       WHEN NVL(num_sights, 0) = 2 THEN 2
                       WHEN NVL(num_sights, 0) = 3 THEN 3
                       WHEN NVL(num_sights, 0) = 4 THEN 4
                       WHEN NVL(num_sights, 0) >= 5 THEN 5
                       ELSE 0
                END AS num_sights
        FROM alg_prd.ods_store_poi_features_df
        WHERE ds = '20240710'
    ) p
        ON a.store_code = p.store_code
    left join dish_imf dish_im
    on a.store_code = dish_im.store_code
    WHERE a.ds <= '${bizdate}'
      AND a.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')

),

actual_sales_data AS (
    -- 真实销量数据
    SELECT  a.store_code,
            a.dish_unicode,
            a.ds,
            a.dish_code,
            SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT  store_code,
                dish_unicode,
                mdm_dish_id,
                ds,
                dish_name,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT  dish_connect_stan_id,
                CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
                CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
                CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
                ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds
)
-- SELECT * from actual_sales_data where dish_unicode='1002021' and store_code='123566';
,

urgent_activity_data AS (
    -- 紧急活动数据
    SELECT *
    FROM alg_prd.dwd_urgent_history_df
    WHERE ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
),

sales_with_activity_label AS (
    -- 真实销量 + 活动标签
    SELECT  a.*,
            IF(b.dish_unicode IS NOT NULL, 1, 0) AS act_label
    FROM actual_sales_data a
    LEFT JOIN urgent_activity_data b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.ds
),

sales_with_empty_label AS (
    -- 真实销量 + 活动标签 + 售罄/加量标签
    SELECT  a.*,
            CASE WHEN EXISTS (
                SELECT 1
                FROM uds.ads_itm_sell_out_increase_di b
                WHERE a.store_code = b.store_code
                  AND a.dish_code = b.dish_code
                  AND a.ds >= DATE_FORMAT(CAST(b.create_time AS TIMESTAMP), 'yyyyMMdd')
                  AND a.ds <= DATE_FORMAT(CAST(b.cancle_time AS TIMESTAMP), 'yyyyMMdd')
                  AND b.ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
            ) THEN 1 ELSE 0 END AS empty_label
    FROM sales_with_activity_label a
),

dish_mapping_data AS (
    -- 菜品映射关系：菜品分类 -> dish_unicode
    SELECT 
           dish_unicode,
           dish_type_children_code,
           store_code,
           dish_type_parent_code,
           avg(dish_price) as dish_price,
           dish_type,
           dish_code

    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
      AND is_delete = 'N'
      AND is_sale = 'Y'
      AND ds = MAX_PT('cmdm.dim_itm_dish')
      GROUP BY            dish_unicode,
           dish_type_children_code,
           store_code,
           dish_type_parent_code,dish_type,dish_code
),

base_feature_with_dish AS (
    -- 基础特征补充 dish_unicode
    SELECT  a.*,
            b.dish_unicode,
            dish_type_parent_code,
           dish_price,
           dish_type,
           dish_code
    FROM base_feature_data a
    INNER JOIN dish_mapping_data b
        ON a.dish_type_children_code = b.dish_type_children_code
       AND a.store_code = b.store_code
    where b.dish_code in (select dish_code from tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D'))
),

feature_with_sales_label AS (
    -- 基础特征补充真实销量和标签
    SELECT  a.*,
            b.sale_quantity,
            b.act_label,
            b.empty_label
    FROM base_feature_with_dish a
    LEFT JOIN sales_with_empty_label b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.ds
    
) ,

feature_with_table_qty AS (
    -- 补充分时段桌数
    SELECT  a.*
    FROM feature_with_sales_label a

),

revised_sales_data AS (
    -- 修正销量数据
SELECT  store_code
        ,dish_unicode
        ,ds
        ,cast(MAX(sale_quantity) as INT) AS sale_quantity
FROM    alg_prd.ods_forecast_dish_sale_statistics_fix_di
WHERE   ds > 20240501
AND     ds < ${bizdate}
GROUP BY store_code
         ,dish_unicode
         ,ds
UNION
SELECT  store_code
        ,dish_unicode
        ,ds
        ,MAX(sale_quantity) AS sale_quantity
FROM    actual_sales_data
WHERE   ds = ${bizdate}
GROUP BY store_code
         ,dish_unicode
         ,ds
),
online_model_forecast as (
     SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  source
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds >20240401 and forecast_date = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -1) as STRING ),'-','')
),
final_feature_data AS ( -- t+1对比
    -- 最终特征表
    SELECT  a.*,
            b.sale_quantity AS revise_quantity,
            c.forecast_qty as baseline_forecast_qty
    FROM feature_with_table_qty a
    LEFT JOIN revised_sales_data b
        ON a.store_code = b.store_code
       AND a.dish_unicode = b.dish_unicode
       AND a.ds = b.ds
    left JOIN online_model_forecast c 
    ON a.store_code = c.store_code
    AND a.dish_unicode = c.dish_unicode
    AND a.ds = c.forecast_date
)
SELECT     store_code
        ,area_city_id
        ,area_level
        ,pro_id
        ,mj
        ,dish_type_children_code
        ,day_of_week
        ,ds
        ,day_weather_code
        ,day_air_temperature
        ,night_weather_code
        ,night_air_temperature
        ,num_residence
        ,num_school
        ,num_shopping
        ,num_catering
        ,num_sights
        ,dish_unicode
        ,sale_quantity
        ,revise_quantity
        ,baseline_forecast_qty
        ,dish_type_parent_code,
           dish_price,
           dish_type,
           dish_code
FROM final_feature_data
            GROUP BY store_code
                     ,area_city_id
                     ,area_level
                     ,pro_id
                     ,mj
                     ,dish_type_children_code
                     ,day_of_week
                     ,ds
                     ,day_weather_code
                     ,day_air_temperature
                     ,night_weather_code
                     ,night_air_temperature
                     ,num_residence
                     ,num_school
                     ,num_shopping
                     ,num_catering
                     ,num_sights
                     ,dish_unicode
                     ,sale_quantity
                     ,revise_quantity
                     ,baseline_forecast_qty
                     ,dish_type_parent_code,
           dish_price,
           dish_type,
           dish_code;




-- ---
-- SELECT store_code from  argo_2.dwd_forecast_dish_feature_newa_di
-- where ds='20260510' and bizdate='20260510'  GROUP BY store_code;
-- ---
-- SELECT dish_type_parent_code  from  argo_2.dwd_forecast_dish_feature_newa_di
-- where ds='20260510' and bizdate='20260510'  GROUP BY dish_type_parent_code;
-- --
-- SELECT dish_type_parent_code from  argo_2.dwd_forecast_dish_feature_newa_low_di
-- where ds='20260510' and bizdate='20260510' GROUP BY dish_type_parent_code;


-- --
-- SELECT  dish_type_parent_name,dish_type_parent_code,COUNT(1) from(
--   SELECT  dish_type_parent_name,dish_type_parent_code,dish_unicode
--     FROM    cmdm.dim_itm_dish
--     WHERE   ds = ${bizdate}
--     AND     is_sale = 'Y'
--     AND     is_delete = 'N'
--     AND     dish_unicode IS NOT NULL
--     GROUP BY dish_type_parent_name,dish_type_parent_code,dish_unicode)
-- GROUP BY dish_type_parent_name,dish_type_parent_code;


-- ---
-- SELECT dish_type_children_code
--   FROM alg_prd.ods_forecast_dish_classify_reg_di
--   where ds='20260510' GROUP BY dish_type_children_code;


-- ---
-- SELECT * from  argo_2.dwd_forecast_dish_feature_newa_di
-- where ds='20260510' and bizdate='20260510';
 
 --- 
 SELECT sum(ABS(baseline_forecast_qty-revise_quantity))/SUM(revise_quantity)
 FROM argo_2.dwd_forecast_dish_feature_newa_di
 WHERE ds = '20260610' and bizdate='20260604';


---
 SELECT sum(ABS(baseline_forecast_qty-sale_quantity))/SUM(sale_quantity)
 FROM argo_2.dwd_forecast_dish_feature_newa_di
 WHERE ds = '20260605' and bizdate='20260604';
--
 SELECT *
 FROM argo_2.dwd_forecast_dish_feature_newa_di
 WHERE ds = '20260605' and bizdate='20260604';
-- ---
create table uat.dwd_forecast_dish_feature_newa_di_0516 as 
SELECT
  store_code,
  area_city_id,
  area_level,
  pro_id,
  mj,
  dish_type_children_code,
  day_of_week,
  bizdate,
  day_weather_code,
  day_air_temperature,
  night_weather_code,
  night_air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights,
  dish_unicode,
  sale_quantity,
  revise_quantity,
  baseline_forecast_qty,
  dish_type_parent_code,
  dish_price,
  dish_type,
  dish_code
 FROM argo_2.dwd_forecast_dish_feature_newa_di
 WHERE ds = '20260515';