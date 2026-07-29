--@exclude_input=cmdm.dim_date_ya
--@exclude_input=alg_prd.dwd_dish_basck_classify_df
--odps sql 
--********************************************************************--
--创建时间:2023-03-28 14:18:10
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--DROP TABLE IF EXISTS alg_prd_dev.dwd_itm_dish_level_ABC_wi;
--CREATE TABLE alg_prd_dev.dwd_itm_dish_level_ABC_wi(
--    store_code STRING    COMMENT '店' ,
--    store_name STRING    COMMENT '店名' ,
--    dish_type_children_code STRING    COMMENT '类' ,
--    dish_type_children_name STRING    COMMENT '类名' ,
--    dish_unicode STRING    COMMENT '菜品短编码' ,
--    dish_name STRING    COMMENT '菜名' ,
--    sale_quantity DOUBLE    COMMENT '销量' ,
--    qty_sum DOUBLE    COMMENT '累加值' ,
--    qty_total DOUBLE    COMMENT '总销量' ,
--    qty_tag DOUBLE    COMMENT '占总类别比例' ,
--    is_abc STRING    COMMENT 'ABC等级' ,
--    etl_time STRING    COMMENT 'etl_time' 
--)  COMMENT '销量ABC品;'
--PARTITIONED BY (ws STRING) 
--lifecycle 36500 ;

WITH tmp AS (
--菜品维表 关联 门店销售表
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.store_code
        ,a.store_name
        ,a.dish_code
        ,a.dish_unicode
        ,a.dish_name
        ,fl.category_id AS dish_type_children_code
        ,fl.category_name AS dish_type_children_name
        ,a.is_sale
        ,a.is_delete
        ,a.ds
FROM    cmdm.dim_itm_dish AS a
LEFT JOIN (SELECT store_code,dish_code,category_id,category_name
            FROM alg_prd.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.store_code = fl.store_code
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.store_code is not NULL 
) t0
LEFT JOIN 
(
SELECT  dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT) AS sale_quantity
        --,ds
FROM    (
            SELECT  dish_connect_stan_id
                    ,pay_quantity
                    ,ds
            FROM    edw_prd.dws_trd_dish_sale_shop_di    --商品销量
            WHERE   ds <= '${bizdate}'    --菜品维表，过去一周的汇总
            AND     ds > TO_CHAR (DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd')
        ) 
GROUP BY dish_connect_stan_id
        --,ds
) t1
ON t0.mdm_dish_id = t1.dish_connect_stan_id
) --tmp
INSERT OVERWRITE TABLE alg_prd.dwd_itm_dish_level_ABC_wi PARTITION (ws='${bizdate}')
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,sale_quantity 
        ,qty_sum 
        ,qty_total 
        ,qty_tag
        ,CASE
            WHEN qty_tag <= 0.6 THEN 'A'
            WHEN qty_tag > 0.6 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.6 THEN 'A' --判断跨临界点的情况
            WHEN qty_tag <= 0.9 THEN 'B'
            WHEN qty_sum/qty_total > 0.9 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.9 THEN 'B' --判断跨临界点的情况
         ELSE 'C'
         END AS is_abc
         ,GETDATE() AS etl_time
FROM tmp
;


----高峰ABC品均值
WITH rl AS (
    SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_day
      ,day_of_week 
FROM cmdm.dim_date_ya
WHERE is_holiday = 0
  AND holiday_type IN ('1','2')
  AND other_holiday_type = 1
  AND REPLACE(SUBSTR(date_time,1,10),'-','') <= '${bizdate}'
)
,df AS (
    SELECT date_day,'0' AS is_gd
    FROM rl
    WHERE day_of_week IN ('1','2','3','4')
    ORDER BY date_day DESC LIMIT 14
)
,gf AS (
    SELECT date_day,'1' AS is_gd
    FROM rl
    WHERE day_of_week IN ('5','6','7')
    ORDER BY date_day DESC LIMIT 14
)
,gdf AS (
    SELECT date_day,is_gd FROM df
    UNION
    SELECT date_day,is_gd FROM gf
)
,tmp AS (
--菜品维表 关联 门店销售表
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.store_code
        ,a.store_name
        ,a.dish_code
        ,a.dish_unicode
        ,a.dish_name
        ,fl.category_id AS dish_type_children_code
        ,fl.category_name AS dish_type_children_name
        ,a.is_sale
        ,a.is_delete
        ,a.ds
FROM    cmdm.dim_itm_dish AS a
LEFT JOIN (SELECT store_code,dish_code,category_id,category_name
            FROM alg_prd.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.store_code = fl.store_code
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.store_code is not NULL 
) t0
LEFT JOIN 
(
SELECT  dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT) AS sale_quantity
        --,ds
FROM    (
            SELECT  dish_connect_stan_id
                    ,pay_quantity
                    ,ds
            FROM    edw_prd.dws_trd_dish_sale_shop_di    --商品销量
            WHERE   ds IN (SELECT date_day FROM gdf WHERE is_gd = 1) --高峰abc均值
        ) 
GROUP BY dish_connect_stan_id
        --,ds
) t1
ON t0.mdm_dish_id = t1.dish_connect_stan_id
) --tmp
INSERT OVERWRITE TABLE alg_prd.dwd_itm_dish_level_abc_hg_wi PARTITION (ws='${bizdate}')
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,sale_quantity 
        ,qty_sum 
        ,qty_total 
        ,qty_tag
        ,CASE
            WHEN qty_tag <= 0.6 THEN 'A'
            WHEN qty_tag > 0.6 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.6 THEN 'A' --判断跨临界点的情况
            WHEN qty_tag <= 0.9 THEN 'B'
            WHEN qty_sum/qty_total > 0.9 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.9 THEN 'B' --判断跨临界点的情况
         ELSE 'C'
         END AS is_abc
         ,GETDATE() AS etl_time
         ,'1' AS if_gdf
FROM tmp
;


----低峰ABC品均值
WITH rl AS (
    SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_day
      ,day_of_week 
FROM cmdm.dim_date_ya
WHERE is_holiday = 0
  AND holiday_type IN ('1','2')
  AND other_holiday_type = 1
  AND REPLACE(SUBSTR(date_time,1,10),'-','') <= '${bizdate}'
)
,df AS (
    SELECT date_day,'0' AS is_gd
    FROM rl
    WHERE day_of_week IN ('1','2','3','4')
    ORDER BY date_day DESC LIMIT 14
)
,gf AS (
    SELECT date_day,'1' AS is_gd
    FROM rl
    WHERE day_of_week IN ('5','6','7')
    ORDER BY date_day DESC LIMIT 14
)
,gdf AS (
    SELECT date_day,is_gd FROM df
    UNION
    SELECT date_day,is_gd FROM gf
)
,tmp AS (
--菜品维表 关联 门店销售表
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY store_code,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.store_code
        ,a.store_name
        ,a.dish_code
        ,a.dish_unicode
        ,a.dish_name
        ,fl.category_id AS dish_type_children_code
        ,fl.category_name AS dish_type_children_name
        ,a.is_sale
        ,a.is_delete
        ,a.ds
FROM    cmdm.dim_itm_dish AS a
LEFT JOIN (SELECT store_code,dish_code,category_id,category_name
            FROM alg_prd.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.store_code = fl.store_code
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.store_code is not NULL 
) t0
LEFT JOIN 
(
SELECT  dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT) AS sale_quantity
        --,ds
FROM    (
            SELECT  dish_connect_stan_id
                    ,pay_quantity
                    ,ds
            FROM    edw_prd.dws_trd_dish_sale_shop_di    --商品销量
            WHERE   ds IN (SELECT date_day FROM gdf WHERE is_gd = 0) --低峰abc均值
        ) 
GROUP BY dish_connect_stan_id
        --,ds
) t1
ON t0.mdm_dish_id = t1.dish_connect_stan_id
) --tmp
INSERT INTO alg_prd.dwd_itm_dish_level_abc_hg_wi PARTITION (ws='${bizdate}')
SELECT 
        store_code
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,sale_quantity 
        ,qty_sum 
        ,qty_total 
        ,qty_tag
        ,CASE
            WHEN qty_tag <= 0.6 THEN 'A'
            WHEN qty_tag > 0.6 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.6 THEN 'A' --判断跨临界点的情况
            WHEN qty_tag <= 0.9 THEN 'B'
            WHEN qty_sum/qty_total > 0.9 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.9 THEN 'B' --判断跨临界点的情况
         ELSE 'C'
         END AS is_abc
         ,GETDATE() AS etl_time
         ,'0' AS if_gdf
FROM tmp
;

