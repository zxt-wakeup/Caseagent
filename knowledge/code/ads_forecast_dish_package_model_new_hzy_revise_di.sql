--odps sql 
--********************************************************************--
--创建时间:2026-04-09 15:34:10
--创建者:黄泽艺-杜娅丽 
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
--创建时间:2023-12-11 17:33:23
--创建者:孙文润 
--所属主题：(菜品预测)
--功能说明：（外卖菜品预测数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--
-- DROP table if EXISTS alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di;
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di(
-- 	store_code STRING,
-- 	 store_name STRING,
-- 	 province_name STRING,
-- 	 city_name STRING,
-- 	 dish_code STRING,
-- 	 dish_unicode STRING,
-- 	 dish_name STRING,
-- 	 package_dish_code STRING,
-- 	 package_dish_name STRING,
-- 	 rel_qty double,
-- 	 for_qty double,
-- 	 adb_time STRING
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('comment'='套餐菜品预测数据');
---预测插入
INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di PARTITION (ds)
SELECT a.store_code
      ,st.store_name
      ,st.province_name
      ,st.city_name
      ,b.dish_code
      ,a.dish_unicode
      ,b.dish_name
      ,b.package_dish_code
      ,b.package_dish_name
      ,0 AS rel_qty
      ,a.forecast_qty AS for_qty
      ,a.adb_time
      ,a.adb_time

  FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di AS a
  LEFT JOIN (SELECT store_code,dish_unicode,dish_name,dish_code,package_dish_code,package_dish_name
               FROM alg_prd.dwd_pg_regularly_task_di
              WHERE ds = '${bizdate}'
        ) AS b
         ON a.store_code = b.store_code
        AND a.dish_unicode = b.dish_unicode
        and a.package_dish_code = b.package_dish_code
  LEFT JOIN cmdm.dim_pub_store_basic AS st
         ON a.store_code = st.store_code
        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  WHERE a.ds = '${bizdate}'
;

----增加实际值
INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di PARTITION (ds = '${bizdate}')
SELECT   a.store_code,
            a.store_name,
            a.province_name,
            a.city_name,
            a.dish_code,
            a.dish_unicode,
            a.dish_name,
            a.package_dish_code,
            a.package_dish_name,
            cast(b.real_qty as DOUBLE) as rel_qty,
            a.for_qty,
            a.adb_time
  FROM alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di AS a
  LEFT JOIN alg_prd.dwd_pg_regularly_task_di AS b
         ON a.store_code = b.store_code
        AND a.dish_unicode = b.dish_unicode
        and a.package_dish_code = b.package_dish_code
        AND a.ds = b.ds
 WHERE a.ds = '${bizdate}'
;

--
-- SELECT * from alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di
-- where ds = '${bizdate}';

-- --
-- SELECT  sum(abs(rel_qty - for_qty)) / sum(rel_qty)
--  from alg_prd.ads_forecast_dish_package_model_new_hzy_revise_di
-- where ds = '${bizdate}';