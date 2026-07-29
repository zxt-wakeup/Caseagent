---- 

SELECT
  store_code,
  package_dish_code,
  dish_unicode,
  adb_time,
  forecast_qty,
  is_available_today,
  source,
  ds
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260322';

 ---
 SELECT
  a.store_code,
  a.package_dish_code,
  a.dish_unicode,
  a.adb_time,
  a.forecast_qty,
  b.forecast_qty as forecast_qty_b
 FROM alg_prd_dev.dwd_forecast_dish_package_model_new_hzy_revise_di a
 left join alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di b
 on a.store_code = b.store_code
 and a.package_dish_code = b.package_dish_code
and a.dish_unicode = b.dish_unicode
and a.adb_time = b.adb_time
and b.ds = a.ds  
WHERE a.ds = '20260323' and a.forecast_qty!=cast(b.forecast_qty as DOUBLE)
;

 ---- 外卖预测结果分析
 SELECT
  store_code,
  dish_code,
  dish_unicode,
  adb_time,
  qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_takeaway_forecast_model_di
 WHERE ds = '20260325' 
 AND source = 'lgbm';


 
 --- 新模型
 SELECT
  store_code,
  dish_code,
  dish_unicode,
  adb_time,
  qty,
  calc_log,
  version,
  ds,
  model
 FROM alg_prd.dwd_store_tk_dish_qty_log_df
 WHERE ds = '20260325' 
 AND model = 'lgbv1';

 ---
 -- 新模型多出来的
SELECT
  COUNT(1)
FROM alg_prd.dwd_store_tk_dish_qty_log_df n
LEFT JOIN alg_prd.dwd_takeaway_forecast_model_di o
  ON n.store_code = o.store_code
 AND n.dish_code = o.dish_code
 AND n.adb_time = o.adb_time
 AND o.ds = '20260325'
 AND o.source = 'lgbm'
WHERE n.ds = '20260325'
  AND n.model = 'lgbv1'
  AND o.store_code IS NULL;

---
SELECT
  COUNT(1)
FROM alg_prd.dwd_takeaway_forecast_model_di o
LEFT JOIN alg_prd.dwd_store_tk_dish_qty_log_df n
  ON n.store_code = o.store_code
 AND n.dish_code = o.dish_code
 AND n.adb_time = o.adb_time
 AND n.ds = '20260325'
 AND n.model = 'lgbv1'
WHERE o.ds = '20260325'
  AND o.source = 'lgbm'
  AND n.store_code IS NULL;

  --
 
  SELECT
COUNT(1)
FROM (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260325'
      AND model = 'lgbv1'
) n
LEFT JOIN (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260325'
      AND source = 'lgbm'
) o
ON n.store_code = o.store_code
AND n.dish_unicode = o.dish_unicode
WHERE o.store_code IS NULL;

--
SELECT
COUNT(1)
FROM (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.dwd_takeaway_forecast_model_di
    WHERE ds = '20260325'
      AND source = 'lgbm'
) o
LEFT JOIN (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.dwd_store_tk_dish_qty_log_df
    WHERE ds = '20260325'
      AND model = 'lgbv1'
) n
ON n.store_code = o.store_code
AND n.dish_unicode = o.dish_unicode
WHERE n.store_code IS NULL;


---
SELECT
  store_code,
  dish_code,
  dish as dish_unicode,
  type,
  adb_time
 FROM alg_prd.dwd_store_tk_dish_feature_df
 WHERE ds = '20260325';

 ---
 SELECT
  o.store_code,
  o.dish_unicode
FROM (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds >= 20251125 and ds<=20260325
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1'
) o
LEFT JOIN (
    SELECT DISTINCT store_code, dish AS dish_unicode
    FROM alg_prd.dwd_store_tk_dish_feature_df
    WHERE ds = '20260325'
) n
ON n.store_code = o.store_code
AND n.dish_unicode = o.dish_unicode
WHERE n.store_code IS NULL;

--
SELECT
  n.store_code,
  n.dish_unicode
FROM (
    SELECT DISTINCT store_code, dish AS dish_unicode
    FROM alg_prd.dwd_store_tk_dish_feature_df
    WHERE ds = '20260325'
) n
LEFT JOIN (
    SELECT DISTINCT store_code, dish_unicode
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE  ds >= 20251125 and ds<=20260325
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1'
) o
ON n.store_code = o.store_code
AND n.dish_unicode = o.dish_unicode
WHERE o.store_code IS NULL;

--
WITH base_set AS (
    SELECT DISTINCT
        store_code,
        dish_code,
        dish_unicode AS dish
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds = '20260325'
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1'
),
old_pred AS (
    SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_takeaway_forecast_model_di p
    JOIN base_set b
      ON p.store_code = b.store_code
     AND p.dish_code = b.dish_code
     AND p.dish_unicode = b.dish
    WHERE p.ds = '20260325'
      AND p.source = 'lgbm'
),
new_pred AS (
    SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    JOIN base_set b
      ON p.store_code = b.store_code
     AND p.dish_code = b.dish_code
     AND p.dish_unicode = b.dish
    WHERE p.ds = '20260325'
      AND p.model = 'lgbv1'
)
SELECT
    n.store_code,
    n.dish_code,
    n.dish
FROM new_pred n
LEFT JOIN old_pred o
  ON n.store_code = o.store_code
 AND n.dish_code = o.dish_code
 AND n.dish = o.dish
WHERE o.store_code IS NULL;

---
WITH base_set AS (
    SELECT DISTINCT
        store_code,
        dish_code,
        dish_unicode AS dish
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds = '20260329'
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1'
),
old_pred AS (
    SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_takeaway_forecast_model_di p
    JOIN base_set b
      ON p.store_code = b.store_code
     AND p.dish_unicode = b.dish
    WHERE p.ds = '20260329'
      AND p.source = 'lgbm'
),
new_pred AS (
    SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    JOIN base_set b
      ON p.store_code = b.store_code
     AND p.dish_unicode = b.dish
    WHERE p.ds = '20260329'
      AND p.model = 'lgbv1'
)
select COUNT(1) from new_pred;



SELECT
    COUNT(1)
FROM old_pred o
LEFT JOIN new_pred n
  ON n.store_code = o.store_code
 AND n.dish_code = o.dish_code
 AND n.dish = o.dish
WHERE n.store_code IS NULL;



----
WITH base_set AS (
    SELECT DISTINCT
        store_code,
        dish_code,
        dish_unicode AS dish
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds = '20260329'
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1')
SELECT * from alg_prd.dwd_store_tk_dish_feature_df
where ds = '20260329';


---
SELECT COUNT(1) from alg_prd.dwd_store_tk_dish_feature_df
where ds = '20260325' and adb_time='20260325';


---
SELECT COUNT(1) from alg_prd.dwd_store_tk_dish_feature_df 
where ds = '20260325' and adb_time='20260325' ;

---
SELECT  adb_time,COUNT(1)
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    WHERE p.ds = '20260325'
      AND p.model = 'lgbv1' GROUP BY adb_time;

---
SELECT DISTINCT
    t2.store_code,
    t2.dish
FROM (
    SELECT DISTINCT
        p.store_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    WHERE p.ds = '20260325'
      AND p.model = 'lgbv1'
) t2
LEFT JOIN (
    SELECT DISTINCT
        store_code,
        dish
    FROM alg_prd.dwd_store_tk_dish_feature_df
    WHERE ds = '20260325'
      AND adb_time = '20260325'
) t1
ON t2.store_code = t1.store_code
AND t2.dish = t1.dish
WHERE t1.store_code IS NULL;

---
SELECT DISTINCT
    t1.store_code,
    t1.dish
FROM (
    SELECT DISTINCT
        store_code,
        dish
    FROM alg_prd.dwd_store_tk_dish_feature_df
    WHERE ds = '20260329'
      AND adb_time = '20260329'
) t1
LEFT JOIN (
    SELECT DISTINCT
        p.store_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    WHERE p.ds = '20260329'
      AND p.model = 'lgbv1'
) t2
ON t1.store_code = t2.store_code
AND t1.dish = t2.dish
WHERE t2.store_code IS NULL;

---
 SELECT *
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    WHERE p.ds = '20260325'
      AND p.model = 'lgbv1' and store_code='100644' and dish_unicode like "%4293%";


---
WITH base_set AS (
    SELECT DISTINCT
        store_code,
        dish_code,
        dish_unicode AS dish
    FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds = '20260329'
      AND dish_type IS NOT NULL
      AND store_code IS NOT NULL
      AND dish_unicode <> '1'
),
new_pred AS (
    SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    JOIN base_set b
      ON p.store_code = b.store_code
     AND p.dish_code = b.dish_code
     AND p.dish_unicode = b.dish
    WHERE p.ds = '20260329'
      AND p.model = 'lgbv1'
)
SELECT
    b.store_code,
    b.dish_code,
    b.dish
FROM base_set b
LEFT JOIN new_pred n
  ON b.store_code = n.store_code
 AND b.dish_code = n.dish_code
 AND b.dish = n.dish
WHERE n.store_code IS NULL;



--- 特征 有吗
SELECT *
    FROM alg_prd.dwd_store_tk_dish_feature_df
    WHERE ds = '20260329'
      AND adb_time = '20260329' and store_code='100692' and dish='20019';

---
 SELECT DISTINCT
        p.store_code,
        p.dish_code,
        p.dish_unicode AS dish
    FROM alg_prd.dwd_store_tk_dish_qty_log_df p
    WHERE p.ds = '20260329'
      AND p.model = 'lgbv1' and store_code='100692';


----
SET odps.sql.type.system.odps2 = true;

WITH store_map AS (
    -- ads_algo_gyl_base_organization_day_df是全量表
    SELECT DISTINCT
        pos_store_id AS shop_id,
        customer_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND nation_name IN ('中国大陆', '中国')
      AND store_name NOT IN ('嗨捞火锅北京一店', '嗨捞火锅北京二店')
),
order_h_dedup AS (
    SELECT
        order_code,
        customer_code,
        TO_CHAR(create_time, 'yyyymmdd') AS order_data
    FROM (
        SELECT
            order_code,
            customer_code,
            create_time,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND order_status IN ('finish', 'process')
    ) t
    WHERE t.rn = 1
),

-- 明细去重：同一订单同一商品同一单位保留一条（取窗口内最新 ds）
order_i_dedup AS (
    SELECT
        order_code,
        sap_product_code,
        NVL(real_ship_num, order_num) AS actual_order_num,
        unit_no
    FROM (
        SELECT
            order_code,
            sap_product_code,
            real_ship_num,
            order_num,
            unit_no,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code, sap_product_code, unit_no
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND item_status IN ('ready', 'delivery', 'init', 'receipt')
    ) t
    WHERE t.rn = 1
),

unit_conv_dedup AS (
    SELECT
        ds,
        material_code,
        material_unit_code,
        MAX(unit_molecule) AS unit_molecule,
        MAX(unit_denominator) AS unit_denominator
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df
    WHERE ds >= '${start_date}'
      AND ds <= '${end_date}'
    GROUP BY
        ds, material_code, material_unit_code
),

real_order_label AS (
    SELECT
        h.customer_code,
        i.sap_product_code AS material_code,
        h.order_data,
        CAST(
            SUM(
                NVL(i.actual_order_num * c.unit_molecule / c.unit_denominator, 0)
            ) AS DOUBLE
        ) AS calc_date_real_order_label
    FROM order_h_dedup h
    INNER JOIN order_i_dedup i
        ON h.order_code = i.order_code
    INNER JOIN unit_conv_dedup c
        ON h.order_data = c.ds
       AND i.sap_product_code = c.material_code
       AND i.unit_no = c.material_unit_code
    GROUP BY
        h.customer_code,
        i.sap_product_code,
        h.order_data
)
SELECT * FROM real_order_label
;

----
SELECT
  store_code,
  dish_code,
  dish_unicode,
  adb_time,
  qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_takeaway_forecast_model_di
 WHERE ds = '20260330' 
 AND source = 'lgbm';


--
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
 WHERE ds = '20260329' 
 AND source = 'lgbm' and package_dish_code = '1000001329';

 ---
 select * from alg_prd.dwd_pg_regularly_task_di
 where ds>20260320 and package_dish_name like "%第五人格%";

 --
 SELECT *
    FROM udi.ods_ipms_wf_task_record_df 
        LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
    WHERE ds = '${bizdate}'
        AND task_type IN ('20','SC24')
        AND nation_code IN ('CN','CHN')
        AND dr = 'N'
        AND product_name NOT LIKE '%测试%' and product_name like "%人格%";


---
 select
        store_code,
        dish_code as package_dish_code,
        ds,
        count(distinct pos_id) as pos_cnt
    from edw_prd.dwd_trd_order_di
    where ds >= ${month_2}
      and dish_type = '4'
      and pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds >= ${month_2}
              and pay_status = '2'
        )
        and dish_name like "%三角洲%"
    group by
        store_code,
        dish_code,
        ds;

---
SELECT
  pos_store_id,material_code,COUNT(1)
 from( select distinct * 
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026033111')
 GROUP BY pos_store_id,material_code HAVING COUNT(1) > 1;
---
SELECT DISTINCT * 
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026033111' and pos_store_id='66B09B3A6D329403000163E32A492083'
 and material_code='4043184';

 ---
 SELECT
  pos_store_id,material_code,COUNT(1)
 from( select distinct * 
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026033111')
 GROUP BY pos_store_id,material_code HAVING COUNT(1) > 1;

 --
 SELECT
    pos_store_id,
    material_code,
    COUNT(1) AS dup_cnt
FROM (
    SELECT  *
    FROM argo_2.dwd_strategy_inputdata_normal_remake_hf
    WHERE ds = 2026033111
) t
GROUP BY pos_store_id, material_code
HAVING COUNT(1) > 1;

--
SELECT
    pos_store_id,
    material_code,
    COUNT(1) AS dup_cnt
FROM (
    SELECT  *
    FROM argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf
    WHERE ds = 2026033111
) t
GROUP BY pos_store_id, material_code
HAVING COUNT(1) > 1;



---
SELECT
    pos_store_id,
    material_code,
    COUNT(1) AS dup_cnt
FROM (
    SELECT  *
    FROM argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf
    WHERE ds = 2026033111
) t
GROUP BY pos_store_id, material_code
HAVING COUNT(1) > 1;


---
 select
        count(distinct st.pos_id) as pos_cnt
        ,MAX(dish_name)
        ,count(1) as cnt2
    from edw_prd.dwd_trd_order_di st
    where st.ds= ${bizdate}
      and st.dish_type = '4' and dish_code='1000001329'
      and st.pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds = ${bizdate}
              and pay_status = '2'
        );
---
WITH table1 as (
 select
        store_code,store_name
        ,count(1) as cnt2
    from edw_prd.dwd_trd_order_di st
    where st.ds= ${bizdate}
      and st.dish_type = '4' and dish_code='1000001329'
      and st.pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds = ${bizdate}
              and pay_status = '2'
        ) GROUP BY store_code,store_name),
table2 as (
    select store_code,alloc_qty from package_start_hood_package_sale_0401 where ds=20260402
),
talbe3 as (
    select a.store_code,a.store_name,a.cnt2,b.alloc_qty from table1 a left JOIN table2 b on a.store_code=b.store_code
)
select * from talbe3;

---- 
select 
    sum(abs(cnt2 - alloc_qty)) / sum(cnt2) as "综合偏差",
    sum(if(abs(cnt2 - alloc_qty) > 5 and abs(cnt2 - alloc_qty) / cnt2 > 0.2, 1, 0)) / count(1) as "综合case"
from talbe3 
;

--
select * from dwd_forecast_dish_package_model_new_hzy_revise_di;



--
SELECT
    adb_time,
  sum(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260403' and package_dish_code='1000001329' and dish_unicode='33510'
 GROUP BY adb_time;

 ---


SELECT *
        FROM alg_prd.dws_forecast_dish_sale_result_di
        WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di') and dish_unicode like "%33510%";

---
SELECT
    *
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260402' and package_dish_code='1000001329' and dish_unicode='33510';

 ---
 drop table uat.tk_ana_linshi_0312;
create table uat.tk_ana_linshi_0312 as
with table1 as (
 SELECT
  adb_time,store_code,dish_unicode,qty
 FROM alg_prd.dwd_store_tk_dish_qty_log_df
 WHERE ds >= '20260401' and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -2) as STRING ),'-','')
 AND model = 'lgbv1' GROUP BY adb_time,store_code,dish_unicode,qty)
 select * from table1;

---
with table1 as (
 SELECT
  a.adb_time,a.store_code,a.dish_unicode,rel_qty,for_qty,nvl(b.qty,0) as for2_qty
 FROM alg_prd.ads_takeaway_forecast_model_di a
left join uat.tk_ana_linshi_0312 b
on a.store_code = b.store_code and a.dish_unicode = b.dish_unicode
and a.adb_time = b.adb_time
 WHERE a.ds <= '20260412' and a.ds>='20260401')
 select   SUM(ABS(rel_qty-for_qty))/SUM(rel_qty) AS "综合偏差o",SUM(ABS(rel_qty-for2_qty))/SUM(rel_qty) AS "综合偏差n",
 SUM(IF(ABS(rel_qty-for_qty)>5 AND ABS(rel_qty-for_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合caseo",
 SUM(IF(ABS(rel_qty-for2_qty)>5 AND ABS(rel_qty-for2_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合casen"
from table1;



---- 
select
    st.ds,
    count(distinct st.pos_id) as pos_cnt
from edw_prd.dwd_trd_order_di st
where st.ds >= 20250402
    and st.dish_type = '4'
    and st.pos_id in (
        select pos_id
        from edw_prd.dwd_trd_pos_bill_di
        where ds >= 20250402
            and pay_status = '2'
    )
and dish_name like "%第五人格%"
group by
    st.ds;


---
SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260405' and package_dish_code='1000001329' and dish_unicode='33510' 
 GROUP BY adb_time;
 ---
 SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260406' and package_dish_code='1000001329' and dish_unicode='33510' 
 GROUP BY adb_time;

 --
  SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260407' and package_dish_code='1000001329' and dish_unicode='33510' 
 GROUP BY adb_time;
 ---
 SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260403' and package_dish_code='1000001329' and dish_unicode='33510' 
 GROUP BY adb_time;
 ---
 SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260404' and package_dish_code='1000001329' and dish_unicode='33510' 
 GROUP BY adb_time;




 ---
 drop table if exists uat.package_forecast_contrast0323;

create table if not exists uat.package_forecast_contrast0323 as
with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        nvl(c.real_qty, 0) as rel_qty,
        a.forecast_qty as for_qty,
        nvl(b.forecast_qty, 0) as for2_qty,
        nvl(d.forecast_qty, 0) as for3_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di a

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            replace(substr(adb_time, 1, 10), '-', '') as adb_time,
            forecast_qty,
            calc_log,
            version,
            ds,
            source
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
        where ds >= '20260228'
          and source = 'lgbm2'
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
       and a.ds = b.ds

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds >= '20260228'
    ) c
        on a.store_code = c.store_code
       and a.package_dish_code = c.package_dish_code
       and a.dish_unicode = c.dish_unicode
       and a.adb_time = c.adb_time

    left join (
        select
            COALESCE(b1.store_new_code,store_code) as store_code,
            package_dish_code,
            dish_unicode,
            adb_time,
            forecast_qty,
            is_available_today,
            source,
            ds
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di a
        left JOIN (SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping) b1 on a.store_code = b1.store_old_code
        where ds >= '20260228'
          and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -1) as string), '-', '')
    ) d
        on a.store_code = d.store_code
       and a.package_dish_code = d.package_dish_code
       and a.dish_unicode = d.dish_unicode
       and a.adb_time = d.adb_time
       and a.ds = d.ds

    where a.ds >= '20260228'
      and a.source = 'lgbm'
      and a.adb_time = replace(cast(date_sub(to_date(a.ds, 'yyyymmdd'), -1) as string), '-', '')
      and b.store_code is not null
)
select *
from table1
;

select adb_time,
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3"
from uat.package_forecast_contrast0323
where adb_time>=20260323 GROUP BY adb_time
 ;

 --
 
select adb_time,
    round(sum(abs(rel_qty - for3_qty)) / sum(rel_qty),2) as "综合偏差v3"
from uat.package_forecast_contrast0323
where adb_time>=20260403 and adb_time<20260408 GROUP BY adb_time
 ;
 ---
 select 
    round(sum(abs(rel_qty - for3_qty)) / sum(rel_qty),2) as "综合偏差v3"
from uat.package_forecast_contrast0323
where adb_time>=20260403 and adb_time<20260408 
 ;

 --
  SELECT
    adb_time,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds >20260402 and package_dish_code='1000001329' and dish_unicode='33510' 
 and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -1) as STRING ),'-','')
 GROUP BY adb_time;




 ---
SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and benefit_name like "%第五人格%";

-- activity
SELECT send_time,substr(DATEADD(send_time,8,'hh'),1,10) as send_time_day
FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and benefit_name like "%第五人格%" 
and benefit_name like "%双人餐%" limit 1000;

----
 SELECT
       *
    FROM edw_prd.dwd_mbr_new_coupon_record_df
    WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
      AND benefit_name LIKE '%第五人格%'
      AND benefit_name LIKE '%双人餐%';

---
WITH base AS (
    SELECT
        SUBSTR(DATEADD(send_time,   -8, 'hh'), 1, 10) AS buy_day,   -- 购买日
        SUBSTR(DATEADD(verifi_time, -8, 'hh'), 1, 10) AS hx_day,    -- 核销日
        is_hx
    FROM edw_prd.dwd_mbr_new_coupon_record_df
    WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
      AND benefit_name LIKE '%第五人格%'
      AND benefit_name LIKE '%双人餐%'
),

-- 每天购买数量
buy_daily AS (
    SELECT
        buy_day AS stat_day,
        COUNT(1) AS buy_cnt
    FROM base
    WHERE buy_day IS NOT NULL
    GROUP BY buy_day
),

-- 每天核销数量
hx_daily AS (
    SELECT
        hx_day AS stat_day,
        COUNT(1) AS hx_cnt
    FROM base
    WHERE is_hx = 'Y'
      AND hx_day IS NOT NULL
    GROUP BY hx_day
),

-- 合并所有出现过的日期
all_days AS (
    SELECT stat_day FROM buy_daily
    UNION
    SELECT stat_day FROM hx_daily
),

day_detail AS (
    SELECT
        d.stat_day,
        NVL(b.buy_cnt, 0) AS buy_cnt,
        NVL(h.hx_cnt, 0)  AS hx_cnt
    FROM all_days d
    LEFT JOIN buy_daily b
        ON d.stat_day = b.stat_day
    LEFT JOIN hx_daily h
        ON d.stat_day = h.stat_day
)

SELECT
    stat_day                                              AS dt,
    buy_cnt                                               AS 当日购买数量,
    SUM(buy_cnt) OVER (ORDER BY stat_day)                 AS 累积购买数量,
    hx_cnt                                                AS 当日核销数量,
    SUM(hx_cnt) OVER (ORDER BY stat_day)                  AS 累积核销数量,
    SUM(buy_cnt) OVER (ORDER BY stat_day)
      - SUM(hx_cnt) OVER (ORDER BY stat_day)              AS 剩余未核销数量
FROM day_detail
ORDER BY dt;

---
 SELECT
        SUBSTR(DATEADD(send_time,   -8, 'hh'), 1, 10) AS buy_day,   -- 购买日
        SUBSTR(DATEADD(verifi_time, -8, 'hh'), 1, 10) AS hx_day,    -- 核销日
        is_hx
    FROM edw_prd.dwd_mbr_new_coupon_record_df
    WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
      AND benefit_name LIKE '%第五人格%'
      AND benefit_name LIKE '%双人餐%';

----
 SELECT
       is_available
    FROM edw_prd.dwd_mbr_new_coupon_record_df
    WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
      AND benefit_name LIKE '%第五人格%'
      AND benefit_name LIKE '%双人餐%' GROUP BY is_available;


--
drop table uat.tk_ana_linshi_0312;
create table uat.tk_ana_linshi_0312 as
with table1 as (
 SELECT
  adb_time,store_code,dish_unicode,qty
 FROM alg_prd.dwd_takeaway_forecast_model_di
 WHERE ds >= '20260323' and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -2) as STRING ),'-','')
 AND source = 'lgbm' GROUP BY adb_time,store_code,dish_unicode,qty)
 select * from table1;


--
with table1 as (
 SELECT
  a.adb_time,a.store_code,a.dish_unicode,rel_qty,for_qty,nvl(b.qty,0) as for2_qty
 FROM alg_prd.ads_takeaway_forecast_model_di a
left join uat.tk_ana_linshi_0312 b
on a.store_code = b.store_code and a.dish_unicode = b.dish_unicode
and a.adb_time = b.adb_time
 WHERE a.ds <= '20260412' and a.ds>='20260323')
 select  adb_time,SUM(ABS(rel_qty-for_qty))/SUM(rel_qty) AS "综合偏差o",SUM(ABS(rel_qty-for2_qty))/SUM(rel_qty) AS "综合偏差n",
 SUM(IF(ABS(rel_qty-for_qty)>5 AND ABS(rel_qty-for_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合caseo",
 SUM(IF(ABS(rel_qty-for2_qty)>5 AND ABS(rel_qty-for2_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合casen"
from table1 GROUP BY adb_time;
---
with table1 as (
 SELECT
  a.adb_time,a.store_code,a.dish_unicode,rel_qty,for_qty,nvl(b.qty,0) as for2_qty
 FROM alg_prd.ads_takeaway_forecast_model_di a
left join uat.tk_ana_linshi_0312 b
on a.store_code = b.store_code and a.dish_unicode = b.dish_unicode
and a.adb_time = b.adb_time
 WHERE a.ds <= '20260412' and a.ds>='20260403')
 select  SUM(ABS(rel_qty-for_qty))/SUM(rel_qty) AS "综合偏差o",SUM(ABS(rel_qty-for2_qty))/SUM(rel_qty) AS "综合偏差n",
 SUM(IF(ABS(rel_qty-for_qty)>5 AND ABS(rel_qty-for_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合caseo",
 SUM(IF(ABS(rel_qty-for2_qty)>5 AND ABS(rel_qty-for2_qty)/rel_qty>0.2,1,0))/COUNT(1) as "综合casen",
 
    sum(if(for2_qty - rel_qty > 5 and (for2_qty - rel_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "正向badcase率",


    sum(if(rel_qty - for2_qty > 5 and (rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "逆向badcase率",


    sum(if(abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合badcase率"
from table1;

---
drop table if exists uat.package_forecast_contrast0323;

create table if not exists uat.package_forecast_contrast0323 as
with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        nvl(c.real_qty, 0) as rel_qty,
        a.forecast_qty as for_qty,
        nvl(b.forecast_qty, 0) as for2_qty,
        nvl(d.forecast_qty, 0) as for3_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di a

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            replace(substr(adb_time, 1, 10), '-', '') as adb_time,
            forecast_qty,
            calc_log,
            version,
            ds,
            source
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
        where ds >= '20260228'
          and source = 'lgbm2'
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
       and a.ds = b.ds

    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds >= '20260228'
    ) c
        on a.store_code = c.store_code
       and a.package_dish_code = c.package_dish_code
       and a.dish_unicode = c.dish_unicode
       and a.adb_time = c.adb_time

    left join (
        select
            COALESCE(b1.store_new_code,store_code) as store_code,
            package_dish_code,
            dish_unicode,
            adb_time,
            forecast_qty,
            is_available_today,
            source,
            ds
        from alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di a
        left JOIN (SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping) b1 on a.store_code = b1.store_old_code
        where ds >= '20260228'
          and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -2) as string), '-', '')
    ) d
        on a.store_code = d.store_code
       and a.package_dish_code = d.package_dish_code
       and a.dish_unicode = d.dish_unicode
       and a.adb_time = d.adb_time
       and a.ds = d.ds

    where a.ds >= '20260228'
      and a.source = 'lgbm'
      and a.adb_time = replace(cast(date_sub(to_date(a.ds, 'yyyymmdd'), -2) as string), '-', '')
      and b.store_code is not null
)
select *
from table1
;

select adb_time,
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3"
from uat.package_forecast_contrast0323
GROUP BY adb_time
;

---
select     sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3",

    sum(if(for3_qty - rel_qty > 5 and (for3_qty - rel_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "正向badcase率v3",


    sum(if(rel_qty - for3_qty > 5 and (rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "逆向badcase率v3",


    sum(if(abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合badcase率v3"

from uat.package_forecast_contrast0323
where  adb_time>=20260323 and adb_time<=20260412
;

---- 套餐级别预测偏差
with real as ( select
        store_code,
        dish_code as package_dish_code,
        ds,
        count(distinct pos_id) as pos_cnt
    from edw_prd.dwd_trd_order_di
    where ds >= ${month_2}
      and dish_type = '4'
      and pos_id in (
            select pos_id
            from edw_prd.dwd_trd_pos_bill_di
            where ds >= ${month_2}
              and pay_status = '2'
        )
    group by
        store_code,
        dish_code,
        ds),
forecast as (
    SELECT
  store_code,
  package_dish_code,
  adb_time,
  pred_pos_cnt,
  ds
 FROM alg_prd.dwd_forecast_package_model_new_hzy_di
 WHERE ds > '20260301' and ds< '20260402' and adb_time = replace(cast(date_sub(to_date(a.ds, 'yyyymmdd'), -2) as string), '-', '')
)
select * from real;

----
WITH real AS (
    SELECT
        store_code,
        dish_code AS package_dish_code,
        ds,
        COUNT(DISTINCT pos_id) AS rel_qty
    FROM edw_prd.dwd_trd_order_di
    WHERE ds >= ${month_2}
      AND dish_type = '4'
      AND pos_id IN (
            SELECT pos_id
            FROM edw_prd.dwd_trd_pos_bill_di
            WHERE ds >= ${month_2}
              AND pay_status = '2'
        )
    GROUP BY
        store_code,
        dish_code,
        ds
),

forecast AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        adb_time,
        forecast_qty AS for3_qty
    FROM alg_prd.dwd_forecast_package_model_new_revise_di
    WHERE ds > '20260301'  and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -2) as string), '-', '')
),
base AS (
    SELECT
        r.store_code,
        r.package_dish_code,
        r.ds,
        f.adb_time,
        r.rel_qty,
        f.for3_qty
    FROM real r
    INNER JOIN forecast f
        ON r.store_code = f.store_code
       AND r.package_dish_code = f.package_dish_code
       AND r.ds = f.adb_time
    WHERE r.rel_qty>0
)

SELECT
    SUM(ABS(rel_qty - for3_qty)) / SUM(rel_qty) AS "综合偏差v3",
    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for3_qty) > 5
            AND ABS(rel_qty - for3_qty) / rel_qty > 0.2,
            1, 0
        )
    ) / COUNT(1) AS "综合casev3",

    SUM(
        IF(
            rel_qty > 0
            AND for3_qty - rel_qty > 5
            AND (for3_qty - rel_qty) / rel_qty > 0.2,
            1, 0
        )
    ) / COUNT(1) AS "正向badcase率v3",

    SUM(
        IF(
            rel_qty > 0
            AND rel_qty - for3_qty > 5
            AND (rel_qty - for3_qty) / rel_qty > 0.2,
            1, 0
        )
    ) / COUNT(1) AS "逆向badcase率v3",

    SUM(
        IF(
            rel_qty > 0
            AND ABS(rel_qty - for3_qty) > 5
            AND ABS(rel_qty - for3_qty) / rel_qty > 0.2,
            1, 0
        )
    ) / COUNT(1) AS "综合badcase率v3"
    ,sum(rel_qty) as total_qty
    ,sum(for3_qty) as total_forecast
FROM base
WHERE adb_time >= 20260426 
;

--- 
SELECT ds,SUM(ABS(pos_cnt - baseline_for)) / SUM(pos_cnt),
SUM(pos_cnt) as total_cnt,sum(baseline_for) as total_forecast 
from 
uat.dwd_forecast_dish_package_feature_0527  GROUP BY ds;