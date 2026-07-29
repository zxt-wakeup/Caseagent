--odps sql 
--********************************************************************--
--创建时间:2025-07-17 10:44:52
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH tb AS (
    SELECT ds,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds >= 20250601
    GROUP BY ds,store_code
)
SELECT
  a.adb_time AS 开货日期,
  area AS 区域名称,
  manager_region_name 大区经理, 
  a.store_code AS 门店编码,
  a.store_name AS 门店名称,
  a.parent_category_id AS 品类编码,
  a.parent_category_name AS 品类名称,
  -- ABS(dr_real_qty-forecast_qty))/dr_real_qty) AS 桌数预测准确率,
  forecast_qty AS 预测桌数,
  dr_real_qty AS 昨日桌数,
  -- ABS(mat_qty-material_qty))/mat_qty) AS 物料预测准确率,
  material_qty AS 物料预测销量,
  mat_qty AS 物料实际销量,
  -- ABS(dish_real_qty-dish_for_qty))/dish_real_qty) AS 菜品预测准确率,
  dish_for_qty AS 菜品预测销量,
  dish_real_qty AS 菜品实际销量,
  -- gq_qty)/ql_qty) AS 估清率,
  ql_qty AS 销售物料数量,
  gq_qty AS 沽清物料数量,
  top2 AS 连续2天高估店品,
  low2 AS 连续2天低估店品,
  -- algo_yy)/zs) AS 运营采纳率,
  algo_yy AS 运营采纳量,
  -- algo_st)/zs) AS 门店采纳率,
  algo_st AS 门店采纳量,
  -- (zs) - yy_st))/zs) AS 门店修改率,
  zs - yy_st AS 门店修改量,
  zs AS 推荐量,
  round(SUM(algo_yy)/SUM(zs),2) AS 运营采纳率  
  ,round(SUM(algo_st)/SUM(zs),2) AS 门店采纳率
 FROM alg_prd.ads_jxc_inventory_sales_warning_df a 
 left join  (
     select 
manager_region_name,store_name,store_code,coach_name,zone_name
from cmdm.dim_pub_store_basic where ds='20250716'
 ) b 
 on a.store_code=b.store_code
JOIN tb
ON a.store_code = tb.store_code
AND a.ds = tb.ds
WHERE a.ds >= 20250601
  AND a.parent_category_id IN ('111','113','115')
  AND NVL(zs,0) > 0
;

SELECT *
FROM alg_prd_dev.ads_material_recommend_num_di
WHERE ds='batch5'
LIMIT 100



WITH tb AS (
    SELECT store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds >= 20250601
    GROUP BY store_code
)
SELECT
  --a.adb_time AS 开货日期,
  COUNT(DISTINCT a.store_code) AS 门店数,
  a.parent_category_id AS 品类编码,
  a.parent_category_name AS 品类名称,
  round(SUM(algo_yy)/SUM(zs),2) AS 运营采纳率  
  ,round(SUM(algo_st)/SUM(zs),2) AS 门店采纳率
 FROM alg_prd.ads_jxc_inventory_sales_warning_df a 
 left join  (
     select 
manager_region_name,store_name,store_code,coach_name,zone_name
from cmdm.dim_pub_store_basic where ds='20250716'
 ) b 
 on a.store_code=b.store_code
JOIN tb
ON a.store_code = tb.store_code
WHERE a.ds >= 20250401
  AND a.parent_category_id IN ('111','113','115')
  AND NVL(zs,0) > 0
GROUP BY --a.adb_time,
  a.parent_category_id,
  a.parent_category_name
;

---------------------------
--计算当天核查采纳率
set odps.sql.type.system.odps2 = true;
WITH tb AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
          ,ds
          ,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds >= 20250601
    GROUP BY ds,store_code
)
,table1 AS 
(
    SELECT  adb_time
            ,store_name
            ,store_code
            ,material_code
            ,material_name
            ,parent_category_name
            ,recommendnum AS hc_recommendnum
            ,version
            ,real_order
            ,store_status_name
            ,order_date_recommend_byyy
            ,recommend_byyy
            ,material_base_unit_name
            ,ds
            ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time_y
    FROM    alg_prd.ads_seal_stock_all_index_di AS a
    WHERE   ds >= 20250601
    AND     store_status_name = '营业'
    AND     version IS NOT NULL
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE store_code = tb.store_code
                  AND a.ds = tb.ds
                )
)
,table2 AS 
(
    SELECT  store_code
            ,store_name
            ,material_code
            ,material_name
            ,recommendnum
            ,recommendnum_1
            ,recommendunit
            ,parent_category_name
            ,order_type
            ,SUBSTR(ds,1,8) AS ds
    FROM    alg_prd.ads_algo_material_recommend_check_df AS a
    WHERE   ds >= '20250601'
    AND     ds LIKE '%11'
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE store_code = tb.store_code
                  AND SUBSTR(a.ds,1,8) = tb.adb_time
                )
    --AND     hood_order_type IS NOT NULL
)
---门店采纳运营
SELECT t2.ds,t2.parent_category_name,
    COUNT(*) AS 总记录数,
    SUM(CASE WHEN t1.real_order = t1.hc_recommendnum THEN 1 ELSE 0 END) AS 门店采纳算法匹配记录数,
    ROUND(SUM(CASE WHEN t1.real_order = t1.hc_recommendnum THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS "匹配占比(%)"
FROM table2 t2
JOIN table1 t1 
ON t2.store_code = t1.store_code
AND t2.material_code = t1.material_code
AND t2.ds = t1.adb_time_y
group by t2.ds,t2.parent_category_name;


set odps.sql.type.system.odps2 = true;
WITH tb AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
          ,ds
          ,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds >= 20250601
    GROUP BY ds,store_code
)
,table1 AS 
(
    SELECT  adb_time
            ,store_name
            ,store_code
            ,material_code
            ,material_name
            ,parent_category_name
            ,recommendnum AS hc_recommendnum
            ,version
            ,real_order
            ,store_status_name
            ,order_date_recommend_byyy
            ,recommend_byyy
            ,material_base_unit_name
            ,ds
            ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time_y
    FROM    alg_prd.ads_seal_stock_all_index_di AS a
    WHERE   ds >= 20250601
    AND     store_status_name = '营业'
    AND     version IS NOT NULL
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE store_code = tb.store_code
                  AND a.ds = tb.ds
                )
)
,table2 AS 
(
    SELECT  store_code
            ,store_name
            ,material_code
            ,material_name
            ,recommendnum
            ,recommendnum_1
            ,recommendunit
            ,parent_category_name
            ,order_type
            ,SUBSTR(ds,1,8) AS ds
    FROM    alg_prd.ads_algo_material_recommend_check_df AS a
    WHERE   ds >= '20250601'
    AND     ds LIKE '%11'
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE store_code = tb.store_code
                  AND SUBSTR(a.ds,1,8) = tb.adb_time
                )
    --AND     hood_order_type IS NOT NULL
)
,table3 AS 
(
    SELECT  t2.store_code
            ,t2.store_name
            ,t2.material_code
            ,t2.material_name
            ,recommendnum
            ,recommendnum_1
            ,recommendunit
            ,t2.parent_category_name
            ,order_type
            ,t1.hc_recommendnum
            ,t1.real_order
            ,t1.order_date_recommend_byyy
            ,t1.recommend_byyy
            ,material_base_unit_name
            ,t2.ds
    FROM    table2 t2
    JOIN table1 t1
    ON      t2.store_code = t1.store_code
    AND     t2.material_code = t1.material_code
    AND     t2.ds = t1.adb_time_y
)
---运营采纳算法
SELECT  parent_category_name,ds
        ,COUNT(*) AS 总记录数
        ,SUM(CASE    WHEN hc_recommendnum = recommend_byyy THEN 1 ELSE 0 END) AS 匹配记录数
        ,ROUND(SUM(CASE    WHEN hc_recommendnum = recommend_byyy THEN 1 ELSE 0 END) * 100.0 / COUNT(*),2) AS "匹配占比(%)"
FROM    table3
GROUP BY parent_category_name,ds
;

 

 -------------细粒度回测---------回测数据--------------------------

  SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
          ,ds
          ,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = 20250525
    GROUP BY ds,store_code
 
---------------------------
--计算当天核查采纳率
set odps.sql.type.system.odps2 = true;
WITH tb AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
          ,ds
          ,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df AS a
    WHERE ds = 20250709
      AND EXISTS(
                SELECT 1
            FROM alg_prd.dws_chain_algo_next_frequency_forecast_df AS b
            WHERE b.ds = 20250529
              AND a.store_code = b.store_code
      )
      --AND day_diff = 2 
    GROUP BY ds,store_code
)
,table1 AS (
    SELECT  adb_time
            ,store_name
            ,store_code
            ,material_code
            ,material_name
            ,parent_category_name
            ,recommendnum AS hc_recommendnum
            ,version
            ,real_order
            ,store_status_name
            ,order_date_recommend_byyy
            ,recommend_byyy
            ,material_base_unit_name
            ,ds
            ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time_y
    FROM    alg_prd.ads_seal_stock_all_index_di AS a
    WHERE   ds = 20250709
    AND     store_status_name = '营业'
    AND     version IS NOT NULL
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE a.store_code = tb.store_code 
                )
)
,table2 AS (
    SELECT  store_code
            ,store_name
            ,material_code
            ,material_name
            ,recommendnum 
            ,recommendnum_1
            ,recommendunit
            ,parent_category_name
            ,order_type
            ,SUBSTR(ds,1,8) AS ds
    FROM    alg_prd_dev.ads_algo_material_recommend_check_df AS a
    WHERE   ds = '2025071011'
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE a.store_code = tb.store_code 
                )
    --AND     hood_order_type IS NOT NULL
)
---门店采纳运营
SELECT t2.ds,t2.parent_category_name,
    COUNT(*) AS 总记录数,
    ---生产
    SUM(CASE WHEN t1.real_order = t1.hc_recommendnum THEN 1 ELSE 0 END) AS 门店采纳算法匹配记录数,
    ROUND(SUM(CASE WHEN t1.real_order = t1.hc_recommendnum THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS "匹配占比(%)",
    ---测试
    SUM(CASE WHEN t1.real_order = t2.recommendnum THEN 1 ELSE 0 END) AS 门店采纳算法匹配记录数,
    ROUND(SUM(CASE WHEN t1.real_order = t2.recommendnum THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS "匹配占比(%)",
    ---生产
    SUM(CASE WHEN t1.order_date_recommend_byyy = t1.hc_recommendnum THEN 1 ELSE 0 END) AS 运营采纳算法匹配记录数,
    ROUND(SUM(CASE WHEN t1.order_date_recommend_byyy = t1.hc_recommendnum THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS "匹配占比(%)",
    --测试
    SUM(CASE WHEN t1.order_date_recommend_byyy = t2.recommendnum THEN 1 ELSE 0 END) AS 运营采纳算法匹配记录数,
    ROUND(SUM(CASE WHEN t1.order_date_recommend_byyy = t2.recommendnum THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS "匹配占比(%)"
FROM table2 t2
JOIN table1 t1 
ON t2.store_code = t1.store_code
AND t2.material_code = t1.material_code
AND t2.ds = t1.adb_time_y
group by t2.ds,t2.parent_category_name;


set odps.sql.type.system.odps2 = true;
WITH tb AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
          ,ds
          ,store_code
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df AS a
    WHERE ds = 20250709
      --AND day_diff = 3
      AND EXISTS(
                SELECT 1
            FROM alg_prd.dws_chain_algo_next_frequency_forecast_df AS b
            WHERE b.ds = 20250529
              AND a.store_code = b.store_code
      )
    GROUP BY ds,store_code
)
,table1 AS 
(
    SELECT  adb_time
            ,store_name
            ,store_code
            ,material_code
            ,material_name
            ,parent_category_name
            ,recommendnum AS hc_recommendnum
            ,version
            ,real_order
            ,store_status_name
            ,order_date_recommend_byyy
            ,recommend_byyy
            ,material_base_unit_name
            ,ds
            ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time_y
    FROM    alg_prd.ads_seal_stock_all_index_di AS a
    WHERE   ds = 20250709
    AND     store_status_name = '营业'
    AND     version IS NOT NULL
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE a.store_code = tb.store_code 
                )
)
,table2 AS 
(
    SELECT  store_code
            ,store_name
            ,material_code
            ,material_name
            ,recommendnum
            ,recommendnum_1
            ,recommendunit
            ,parent_category_name
            ,order_type
            ,SUBSTR(ds,1,8) AS ds
    FROM    alg_prd_dev.ads_algo_material_recommend_check_df AS a
    WHERE   ds = '2025071011'
    AND     parent_category_name IN ('冷冻','常温','火锅底料')
    AND EXISTS(SELECT 1 FROM tb
                WHERE a.store_code = tb.store_code 
                )
    --AND     hood_order_type IS NOT NULL
)
,table3 AS 
(
    SELECT  t2.store_code
            ,t2.store_name
            ,t2.material_code
            ,t2.material_name
            ,recommendnum
            ,recommendnum_1
            ,recommendunit
            ,t2.parent_category_name
            ,order_type
            ,t1.hc_recommendnum
            ,t1.real_order
            ,t1.order_date_recommend_byyy
            ,t1.recommend_byyy
            ,material_base_unit_name
            ,t2.ds
    FROM    table2 t2
    JOIN table1 t1
    ON      t2.store_code = t1.store_code
    AND     t2.material_code = t1.material_code
    AND     t2.ds = t1.adb_time_y
)
---运营采纳算法
SELECT  parent_category_name,ds
        ,COUNT(*) AS 总记录数
        ,SUM(CASE    WHEN hc_recommendnum = recommend_byyy THEN 1 ELSE 0 END) AS 匹配记录数
        ,ROUND(SUM(CASE    WHEN hc_recommendnum = recommend_byyy THEN 1 ELSE 0 END) * 100.0 / COUNT(*),2) AS "匹配占比(%)"
FROM    table3
GROUP BY parent_category_name,ds
;




--odps sql 
--********************************************************************--
--创建时间:2025-07-04 13:46:09
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
select adb_time,store_name,store_code,material_code,material_name,parent_category_name,recommendnum as hc_recommendnum,version,real_order,
store_status_name,order_date_recommend_byyy,recommend_byyy,material_base_unit_name from alg_prd.ads_seal_stock_all_index_di
where ds = '20250704'
AND store_status_name = '营业' 
and version is not null
and parent_category_name in ('果蔬','保鲜')
)

,table2 as (
select store_code,store_name,material_code,material_name,recommendnum,recommendnum_1,recommendunit,hood_order_type,order_type from alg_prd_dev.ads_algo_material_recommend_check_df_wxyfruittest
where ds = '2025070311'
and parent_category_name in ('果蔬','保鲜')
and hood_order_type is not null
)
,table3 as (

select t2.store_code,t2.store_name,t2.material_code,t2.material_name,recommendnum,recommendnum_1,recommendunit,hood_order_type,order_type,
t1.hc_recommendnum,t1.real_order,
t1.order_date_recommend_byyy,
t1.recommend_byyy,
material_base_unit_name
from table2 t2
left join table1 t1 
on t2.store_code = t1.store_code
and t2.material_code = t1.material_code
)


select 
hood_order_type,
COUNT(*) AS 总记录数,
    SUM(CASE WHEN recommendnum = real_order THEN 1 ELSE 0 END) AS 匹配记录数,
    ROUND(SUM(CASE WHEN recommendnum = recommend_byyy THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS 匹配占比

from table3
GROUP BY hood_order_type;





SELECT
    COUNT(*) AS 总记录数,
    SUM(CASE WHEN t1.real_order = t1.order_date_recommend_byyy THEN 1 ELSE 0 END) AS 匹配记录数,
    ROUND(SUM(CASE WHEN t1.real_order = t1.order_date_recommend_byyy THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS 匹配占比(%)
FROM table2 t2
LEFT JOIN table1 t1 
ON t2.store_code = t1.store_code
AND t2.material_code = t1.material_code;



select count(1) from alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test
where ds = '2025070310'
and cutoff_flag = 1;

select order_type,COUNT(1) from alg_prd_dev.ads_algo_fruit_vegetable_test
where ds = '2025070410'
GROUP BY order_type;