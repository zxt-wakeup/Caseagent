--odps sql 
--********************************************************************--
--创建时间:2023-03-29 10:10:06
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.sql.hive.compatible=true;

WITH dt AS (SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS dt_time
        FROM cmdm.dim_date_ya
        WHERE is_weekend = '0')
,tb AS (SELECT dish_code
                    ,shop,ds,task_type
                    ,MAX(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT))) AS effect_time
                    ,MAX(product_name) AS product_name
                FROM udi.ods_ipms_wf_task_record_df 
                    LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                WHERE ds = '${bizdate}'
                    AND task_type IN ('20','21')
                    AND nation_code IN ('CN','CHN')
                    AND dr = 'N'
                    AND product_name NOT LIKE '%测试%'
                    --AND shop_name LIKE '%北京新四店%'
                    --AND REPLACE(SUBSTR(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)),1,10),'-','') >= '${bizdate_1}'
                GROUP BY dish_code,shop,ds,task_type
)
,tb2 AS (SELECT dish_code
                ,shop
                ,ds
                ,task_type
                ,effect_time
                ,product_name
                ,row_number() OVER (PARTITION BY shop, dish_code ORDER BY effect_time DESC) AS rn
            FROM tb
            GROUP BY dish_code
                ,shop
                ,ds
                ,task_type
                ,effect_time
                ,product_name)
,zz AS (
        SELECT dish_code
              ,st.store_code
              ,task_type
              ,effect_time
          FROM tb2
          JOIN cmdm.dim_pub_store_basic_lite AS st
            ON tb2.shop = st.store_name
           AND st.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
          WHERE rn = 1
            AND task_type IN ('21','SC25') --套餐批量移除
          AND REPLACE(SUBSTR(effect_time,1,10),'-','') <= '${today}'
)
,pg_s AS (
          SELECT a.store_code
                ,'pg_' || a.dish_unicode AS dish_unicode
                ,a.adb_time AS forecast_date
                ,nvl(SUM(a.forecast_qty),0) AS forecast_qty
                ,a.package_dish_code
            FROM (SELECT
                        store_code,
                        package_dish_code,
                        dish_unicode,
                        adb_time,
                        forecast_qty,
                        is_available_today,
                        source,
                        ds
                        FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
                        WHERE ds = '${bizdate}' ) a
            --AND store_code = '100644'
            GROUP BY a.store_code,a.dish_unicode,a.adb_time,a.package_dish_code
)
,ys AS (
        SELECT store_code
        ,dish_unicode
        ,forecast_date
        ,SUM(forecast_qty) AS forecast_qty
        ,'' AS calc_log
        ,'' AS version
    FROM pg_s
    --WHERE store_code = '110692'
    GROUP BY store_code,dish_unicode,forecast_date)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION (ds='${bizdate}',source = 'lgbm_package')
SELECT ys.store_code
      ,ys.dish_unicode
      ,ys.forecast_date
      ,ys.forecast_qty
      ,ys.calc_log
      ,ys.version
FROM ys

;

---
-- SELECT * from  alg_prd_dev.dwd_forecast_dish_sale_model_di where ds = '${bizdate}' and source='lgbm_package2'
-- ORDER BY forecast_qty desc;
SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_forecast_dish_sale_model_di
 WHERE ds = '20260402' 
 AND source = 'lgbm_package';