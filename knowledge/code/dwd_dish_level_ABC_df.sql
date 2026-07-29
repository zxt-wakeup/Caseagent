--odps sql 
--********************************************************************--
--create time:2025-10-15 15:48:40
--********************************************************************--

set odps.sql.type.system.odps2 = true;


WITH tmp AS (
--菜品维表 关联 门店销售表
SELECT 
        pos_store_id
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.pos_store_id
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
LEFT JOIN (SELECT pos_store_id,dish_code,category_id,category_name
            FROM argo_2.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.pos_store_id = fl.pos_store_id
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.pos_store_id is not NULL 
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
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
INSERT OVERWRITE TABLE argo_2.dwd_dish_level_ABC_df PARTITION (ws='${bizdate}')
SELECT 
        t2.store_code
        ,t2.store_name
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
         ,t1.pos_store_id
FROM tmp t1
left join new_old_store t2
on t1.pos_store_id = t2.pos_store_id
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
        pos_store_id
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.pos_store_id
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
LEFT JOIN (SELECT pos_store_id,dish_code,category_id,category_name
            FROM argo_2.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.pos_store_id = fl.pos_store_id
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.pos_store_id is not NULL 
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
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
INSERT OVERWRITE TABLE argo_2.dwd_itm_dish_level_abc_hg_wi PARTITION (ws='${bizdate}')
SELECT 
        t2.store_code
        ,t2.store_name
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
         ,t1.pos_store_id
FROM tmp t1
left join new_old_store t2
on t1.pos_store_id = t2.pos_store_id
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
        pos_store_id
        ,store_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,dish_unicode
        ,dish_name 
        ,nvl(sale_quantity,0) AS sale_quantity 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC ) AS qty_sum 
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_total
        ,SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code ORDER BY nvl(sale_quantity,0) DESC )/SUM(nvl(sale_quantity,0)) OVER(PARTITION BY pos_store_id,dish_type_children_code) AS qty_tag
FROM 
(
SELECT   a.mdm_dish_id
        ,a.pos_store_id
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
LEFT JOIN (SELECT pos_store_id,dish_code,category_id,category_name
            FROM argo_2.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
        ) AS fl
      ON a.pos_store_id = fl.pos_store_id
     AND a.dish_code = fl.dish_code
WHERE   ds = '${bizdate}'    --菜品维表
AND a.is_delete = 'N' 
--AND is_sale = 'Y'
--AND a.store_code = '100644'
AND  a.pos_store_id is not NULL 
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
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
INSERT INTO argo_2.dwd_itm_dish_level_abc_hg_wi PARTITION (ws='${bizdate}')
SELECT 
        t2.store_code
        ,t2.store_name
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
         ,t1.pos_store_id
FROM tmp t1
left join new_old_store t2
on t1.pos_store_id = t2.pos_store_id
;

