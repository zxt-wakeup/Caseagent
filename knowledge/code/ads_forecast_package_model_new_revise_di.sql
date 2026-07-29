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
-- DROP table if EXISTS alg_prd.ads_forecast_package_model_new_revise_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_forecast_package_model_new_revise_di(
-- 	store_code STRING,
-- 	 store_name STRING,
-- 	 province_name STRING,
-- 	 city_name STRING,
-- 	 package_dish_code STRING,
-- 	 package_dish_name STRING,
-- 	 rel_qty double,
-- 	 for_qty double,
-- 	 adb_time STRING
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('comment'='套餐预测数据');
-- INSERT OVERWRITE TABLE alg_prd_dev.ads_forecast_package_model_new_revise_di PARTITION(ds)
-- SELECT *
-- FROM  alg_prd.ads_forecast_package_model_new_revise_di
-- where ds >= '20260513';

-- --- 
-- SELECT adb_time
-- FROM  alg_prd.ads_forecast_package_model_new_revise_di
-- where ds > '20260513' GROUP BY adb_time;


---预测插入
INSERT OVERWRITE TABLE alg_prd.ads_forecast_package_model_new_revise_di PARTITION (ds)
SELECT a.store_code
      ,st.store_name
      ,st.province_name
      ,st.city_name
      ,b.package_dish_code
      ,b.package_dish_name
      ,0 AS rel_qty
      ,a.forecast_qty AS for_qty
      ,a.adb_time
      ,a.adb_time

  FROM alg_prd.dwd_forecast_package_model_new_revise_di AS a
  LEFT JOIN (SELECT store_code,package_dish_code,package_dish_name
               FROM alg_prd.dwd_pg_regularly_task_di
              WHERE ds = '${bizdate}'  GROUP BY store_code,package_dish_code,package_dish_name
        ) AS b
         ON a.store_code = b.store_code
        and a.package_dish_code = b.package_dish_code
  LEFT JOIN cmdm.dim_pub_store_basic AS st
         ON a.store_code = st.store_code
        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  WHERE a.ds = '${bizdate}'
;

----增加实际值
with store_map AS
(
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
)

,sale_cnt as (
    select
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.dish_code as package_dish_code,
        st.ds,
        count(distinct st.pos_id) as pos_cnt
    from edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    where st.ds  = ${bizdate}
      and st.dish_type = '4'
      and st.pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds = ${bizdate}
              and pay_status = '2'
        )
    group by
        COALESCE(sm.store_new_code, st.store_code),
        st.dish_code,
        st.ds
)

INSERT OVERWRITE TABLE alg_prd.ads_forecast_package_model_new_revise_di PARTITION (ds = '${bizdate}')
SELECT   a.store_code,
            a.store_name,
            a.province_name,
            a.city_name,
            a.package_dish_code,
            a.package_dish_name,
            cast(b.pos_cnt as DOUBLE) as rel_qty,
            a.for_qty,
            a.adb_time
  FROM alg_prd.ads_forecast_package_model_new_revise_di AS a
  LEFT JOIN sale_cnt AS b
         ON a.store_code = b.store_code
        and a.package_dish_code = b.package_dish_code
        AND a.ds = b.ds
 WHERE a.ds = '${bizdate}'
;

--
-- SELECT * from alg_prd.ads_forecast_package_model_new_revise_di
-- where ds = '${bizdate}';

-- --
-- SELECT  sum(abs(rel_qty - for_qty)) / sum(rel_qty)
--  from alg_prd.ads_forecast_package_model_new_revise_di
-- where ds = '${bizdate}';