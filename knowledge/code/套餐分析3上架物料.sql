--odps sql 
--********************************************************************--
--创建时间:2026-03-31 14:38:26
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


 with table1 as (
 SELECT
  *
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260330' and template_type = '兑换券' and dish_code is not null)
 select * from table1 a where  not EXISTS (select 1  FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di b
 WHERE ds = '20260330' 
 AND source = 'lgbm2'  and a.store_code = b.store_code and a.dish_code = b.package_dish_code);

 --
 with table1 as (
 SELECT
  *
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260330' and template_type = '兑换券' and dish_code is not null)
 select * from table1 a where  not EXISTS (select 1  FROM alg_prd.dwd_forecast_dish_package_feature_df b
 WHERE b.dayss = '20260330' and b.ds = '20260330' and a.store_code = b.store_code and a.dish_code = b.package_dish_code);



--
WITH store_map AS (
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

table1 AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code1,
        st.*
    FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds = '20260330'
      AND st.template_type = '兑换券'
      AND st.dish_code IS NOT NULL
)

SELECT *
FROM table1 a
WHERE NOT EXISTS (
    SELECT 1
    FROM alg_prd.dwd_forecast_dish_package_feature_df b
    WHERE b.dayss = '20260330'
      AND b.ds = '20260330'
      AND a.store_code1 = b.store_code
      AND a.dish_code = b.package_dish_code
);
--
 with table1 as (
 SELECT
  *
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260330' and template_type = '兑换券' and dish_code is not null)
 select * from table1 a where  not EXISTS (select 1  FROM alg_prd.dwd_forecast_dish_package_feature_df b
 WHERE b.dayss = '20260330' and b.ds = '20260330' and a.store_code = b.store_code and a.dish_code = b.package_dish_code)
 and store_name not in (SELECT
  store_old_name
 FROM udi.manual_feishu_jm_store_mapping
);

 --- 先确定表里有数
 select *  FROM alg_prd.dwd_forecast_dish_package_feature_df b
 WHERE b.dayss = '20260330' and b.ds = '20260330';

 --- 拿出某个具体的店物料看看 合肥七店
  select *  FROM alg_prd.dwd_forecast_dish_package_feature_df b
 WHERE b.dayss = '20260330' and b.ds = '20260330' and store_code='106806' and dish_code='1000000808';

 ---
   select *  FROM alg_prd.dwd_forecast_dish_package_feature_df b
 WHERE b.dayss = '20260330' and b.ds = '20260330' and store_code='100909' and dish_code='1000001252';

 --- 看下值情况。 没有值。
  SELECT
  store_code,
  store_name,
  package_dish_code,
  package_dish_name,
  dish_code,
  dish_unicode,
  dish_name,
  area_city_id,
  pro_id,
  combo_for_psnnum,
  real_qty,
  ds,
  day_of_week
 FROM alg_prd.dwd_pg_regularly_task_di
    where ds = '20260330' and store_code='133688' and package_dish_code='1000001252';

---
SELECT *
    FROM udi.ods_ipms_wf_task_record_df 
    WHERE ds = '${bizdate}'
 and shop_id='C13353BDA4000000A60000000016E000' and dish_code = '1000001252'
;
---
SELECT *
 FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic');

---
SELECT *
    FROM udi.ods_ipms_wf_task_record_df 
    WHERE ds = '${bizdate}'
 and shop_name like "%北京六店%" and dish_code = '90010430'
;
--
SELECT
  store_code,
  store_name,
  store_old_name,
  pos_store_id,
  sap_store_id,
  customer_code,
  store_new_attribute,
  nation_name,
  nation_code,
  city_code,
  city_level,
  city_name,
  area,
  prov_code,
  prov_name,
  manager_region_name,
  arrival_period,
  yc_brand_code,
  yc_brand_name,
  join_type,
  store_old_code,
  logistic_code,
  logistic_name,
  sale_status,
  sale_status_name,
  ds
 FROM argo_2.ads_algo_gyl_base_organization_day_df
 WHERE ds = '2026033116' and store_old_name='郑州四十一店';


 ---
 SELECT
  store_old_code,
  store_old_name,
  store_new_code,
  store_new_name
 FROM udi.manual_feishu_jm_store_mapping;


 -- 久表有的 新的是不是都有
 set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

old_std AS
(
    SELECT
        COALESCE(sm.store_new_code, o.store_code) AS store_code,
        COALESCE(sm.store_new_name, o.store_name) AS store_name,
        o.dish_unicode,
        MAX(o.real_qty) AS real_qty,
        o.ds
    FROM alg_prd.dwd_pg_regularly_task_di o
    LEFT JOIN store_map sm
        ON o.store_code = sm.store_old_code
    WHERE o.ds = '20260330'
    GROUP BY
        COALESCE(sm.store_new_code, o.store_code),
        COALESCE(sm.store_new_name, o.store_name),
        o.dish_unicode,
        o.ds
),

new_std AS
(
    SELECT
        n.store_code,
        n.store_name,
        n.dish_unicode,
        MAX(n.real_qty) AS real_qty,
        n.ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di n
    WHERE n.ds = '20260330'
    GROUP BY
        n.store_code,
        n.store_name,
        n.dish_unicode,
        n.ds
)

SELECT
    COUNT(1) AS old_total_cnt,
    SUM(CASE WHEN n.store_code IS NOT NULL THEN 1 ELSE 0 END) AS matched_in_new_cnt,
    SUM(CASE WHEN n.store_code IS NULL THEN 1 ELSE 0 END) AS missing_in_new_cnt
FROM old_std o
LEFT JOIN new_std n
    ON o.store_code = n.store_code
   AND o.dish_unicode = n.dish_unicode
   AND o.ds = n.ds
;

---
set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

old_raw AS
(
    SELECT
        store_code,
        store_name,
        dish_unicode,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
),

old_std AS
(
    SELECT
        COALESCE(sm.store_new_code, o.store_code) AS store_code,
        COALESCE(sm.store_new_name, o.store_name) AS store_name,
        o.dish_unicode,
        o.ds
    FROM old_raw o
    LEFT JOIN store_map sm
        ON o.store_code = sm.store_old_code
    GROUP BY
        COALESCE(sm.store_new_code, o.store_code),
        COALESCE(sm.store_new_name, o.store_name),
        o.dish_unicode,
        o.ds
),

new_std AS
(
    SELECT
        store_code,
        store_name,
        dish_unicode,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        store_name,
        dish_unicode,
        ds
),

new_only AS
(
    SELECT
        n.*
    FROM new_std n
    LEFT JOIN old_std o
        ON n.store_code = o.store_code
       AND n.dish_unicode = o.dish_unicode
       AND n.ds = o.ds
    WHERE o.store_code IS NULL
),

new_only_tag AS
(
    SELECT
        n.*,
        CASE
            WHEN EXISTS
            (
                SELECT 1
                FROM old_raw r
                JOIN store_map sm
                  ON r.store_code = sm.store_old_code
                WHERE sm.store_new_code = n.store_code
                  AND r.dish_unicode = n.dish_unicode
                  AND r.ds = n.ds
            )
            THEN 1 ELSE 0
        END AS is_from_renamed_store
    FROM new_only n
)

SELECT
    COUNT(1) AS new_only_cnt,
    SUM(is_from_renamed_store) AS renamed_store_cnt,
    SUM(CASE WHEN is_from_renamed_store = 0 THEN 1 ELSE 0 END) AS not_renamed_store_cnt
FROM new_only_tag
;
---
set odps.sql.type.system.odps2 = true;

WITH old_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
)

SELECT
    COUNT(1) AS old_total_cnt,
    SUM(CASE WHEN n.store_code IS NOT NULL THEN 1 ELSE 0 END) AS exist_in_new_cnt,
    SUM(CASE WHEN n.store_code IS NULL THEN 1 ELSE 0 END) AS missing_in_new_cnt
FROM old_key o
LEFT JOIN new_key n
    ON o.store_code = n.store_code
   AND o.package_dish_code = n.package_dish_code
   AND o.dish_unicode = n.dish_unicode
   AND o.ds = n.ds
;

---
set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_new_code
    FROM udi.manual_feishu_jm_store_mapping
),

old_raw AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

new_only AS
(
    SELECT
        n.*
    FROM new_key n
    LEFT JOIN old_raw o
        ON n.store_code = o.store_code
       AND n.package_dish_code = o.package_dish_code
       AND n.dish_unicode = o.dish_unicode
       AND n.ds = o.ds
    WHERE o.store_code IS NULL
),

new_only_tag AS
(
    SELECT
        n.*,
        CASE
            WHEN EXISTS
            (
                SELECT 1
                FROM old_raw o
                JOIN store_map sm
                  ON o.store_code = sm.store_old_code
                WHERE sm.store_new_code = n.store_code
                  AND o.package_dish_code = n.package_dish_code
                  AND o.dish_unicode = n.dish_unicode
                  AND o.ds = n.ds
            )
            THEN 1 ELSE 0
        END AS is_from_renamed_store
    FROM new_only n
)

SELECT
    COUNT(1) AS new_only_cnt,
    SUM(is_from_renamed_store) AS renamed_store_cnt,
    SUM(CASE WHEN is_from_renamed_store = 0 THEN 1 ELSE 0 END) AS not_renamed_store_cnt
FROM new_only_tag
;

--
set odps.sql.type.system.odps2 = true;

WITH old_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
)
SELECT
    COUNT(1) AS common_cnt,
    SUM(CASE WHEN NVL(o.real_qty, 0) = NVL(n.real_qty, 0) THEN 1 ELSE 0 END) AS same_real_qty_cnt,
    SUM(CASE WHEN NVL(o.real_qty, 0) <> NVL(n.real_qty, 0) THEN 1 ELSE 0 END) AS diff_real_qty_cnt
FROM old_key o
JOIN new_key n
    ON o.store_code = n.store_code
   AND o.package_dish_code = n.package_dish_code
   AND o.dish_unicode = n.dish_unicode
   AND o.ds = n.ds
;

--
set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_new_code,
        store_old_name,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

old_key AS
(
    SELECT
        store_code,
        store_name,
        package_dish_code,
        dish_unicode,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        store_name,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

old_only AS
(
    SELECT
        o.*
    FROM old_key o
    LEFT JOIN new_key n
        ON o.store_code = n.store_code
       AND o.package_dish_code = n.package_dish_code
       AND o.dish_unicode = n.dish_unicode
       AND o.ds = n.ds
    WHERE n.store_code IS NULL
)

SELECT
    *
FROM old_only o
LEFT JOIN store_map sm
    ON o.store_code = sm.store_old_code
where sm.store_old_code is NULL 
;


---
set odps.sql.type.system.odps2 = true;

WITH old_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
)

SELECT
    COUNT(1) AS old_total_cnt,
    SUM(CASE WHEN n.store_code IS NOT NULL THEN 1 ELSE 0 END) AS exist_in_new_cnt,
    SUM(CASE WHEN n.store_code IS NULL THEN 1 ELSE 0 END) AS missing_in_new_cnt
FROM old_key o
LEFT JOIN new_key n
    ON o.store_code = n.store_code
   AND o.package_dish_code = n.package_dish_code
   AND o.dish_unicode = n.dish_unicode
   AND o.ds = n.ds
where o.dish_unicode is not null
;
---
set odps.sql.select.output.showcolumntype=true;
set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_new_code,
        store_old_name,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

old_key AS
(
    SELECT
        store_code,
        store_name,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
      AND dish_unicode IS NOT NULL
    GROUP BY
        store_code,
        store_name,
        package_dish_code,
        dish_unicode,
        ds
),

new_key AS
(
    SELECT
        store_code,
        package_dish_code,
        dish_unicode,
        MAX(real_qty) AS real_qty,
        ds
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
      AND dish_unicode IS NOT NULL
    GROUP BY
        store_code,
        package_dish_code,
        dish_unicode,
        ds
),

old_missing AS
(
    SELECT
        o.*
    FROM old_key o
    LEFT JOIN new_key n
        ON o.store_code = n.store_code
       AND o.package_dish_code = n.package_dish_code
       AND o.dish_unicode = n.dish_unicode
       AND o.ds = n.ds
    WHERE n.store_code IS NULL
)

SELECT
    COUNT(*) AS missing_cnt,
    SUM(CASE WHEN sm.store_old_code IS NOT NULL THEN 1 ELSE 0 END) AS old_store_cnt,
    SUM(CASE WHEN sm.store_old_code IS NULL THEN 1 ELSE 0 END) AS not_old_store_cnt
FROM old_missing o
LEFT JOIN store_map sm
    ON o.store_code = sm.store_old_code
;
---
 SELECT
        if(dish_unicode is null,1,0),COUNT(1)
    FROM alg_prd_dev.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
      GROUP BY if(dish_unicode is null,1,0);

---
 SELECT
        if(dish_unicode is null,1,0),COUNT(1)
    FROM alg_prd.dwd_pg_regularly_task_di
    WHERE ds = '20260330'
      GROUP BY if(dish_unicode is null,1,0);


--
SELECT
  store_code,
  store_name,
  package_dish_code,
  package_dish_name,
  dish_code,
  dish_unicode,
  dish_name,
  area_city_id,
  pro_id,
  day_of_week,
  is_weekend,
  combo_for_psnnum,
  real_qty,
  ds
 FROM alg_prd_dev.dwd_pg_regularly_task_di
 WHERE ds = '20260330' and store_name='' and package_dish_code='1000001252';



 ---
 SELECT
  store_code,
  package_dish_code,
  dish_unicode,
  adb_time,
  forecast_qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di
 WHERE ds = '20260331' 
 AND source = 'lgbm' and store_code='133688';


 ----
  SELECT
  store_code,
  package_dish_code,
  dish_unicode,
  adb_time,
  forecast_qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di
 WHERE ds = '20260331' 
 AND source = 'lgbm' and package_dish_code='1000001329';

 ---
   SELECT
        *
    FROM udi.ods_ipms_wf_task_record_df
    WHERE ds = '${bizdate}'
      AND dr = 'N'
      AND product_name NOT LIKE '%测试%'
      and dish_code='1000001329';