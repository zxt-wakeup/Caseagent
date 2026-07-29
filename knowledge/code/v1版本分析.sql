SELECT
  col0,
  pos_cnt,
  store_code,
  package_dish_code,
  store_name,
  package_dish_name,
  baseline_for,
  forecast_horizon_days,
  single_pred,
  single_pred_calibrated,
  single_pred_blend_calibrated,
  ds
 FROM alg_prd_dev.src_package_forecast
 WHERE ds = '20260610';

--
SELECT
  col0 as forecast_date,
  store_code,
  package_dish_code,
  single_pred_blend_calibrated as forecast_qty
 FROM alg_prd_dev.src_package_forecast
 WHERE ds = '20260610';
 ---
 SELECT
  col0,
    sum(abs(baseline_for-pos_cnt))/SUM(pos_cnt),
        sum(abs(single_pred-pos_cnt))/SUM(pos_cnt),
    sum(abs(single_pred_calibrated-pos_cnt))/SUM(pos_cnt),
    sum(abs(single_pred_blend_calibrated-pos_cnt))/SUM(pos_cnt)

 FROM alg_prd_dev.src_package_forecast
 WHERE ds = '20260610' and pos_cnt>0 GROUP BY col0;



 ---
WITH store_map AS 
(
    SELECT  store_old_code
            ,store_old_name
            ,store_new_code
            ,store_new_name
    FROM    udi.manual_feishu_jm_store_mapping
)

,real_sale AS (
    SELECT  COALESCE(sm.store_new_code, st.store_code) AS store_code,
            st.dish_code AS package_dish_code,
            st.ds,
            COUNT(DISTINCT st.pos_id) AS pos_cnt
    FROM edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${start_day}
      AND st.dish_type = '4'
      AND st.pos_id IN (
          SELECT pos_id
          FROM edw_prd.dwd_trd_pos_bill_di
          WHERE ds >= ${start_day}
            AND pay_status = '2'
      )
    GROUP BY COALESCE(sm.store_new_code, st.store_code),
             st.dish_code,
             st.ds
),

baseline_for AS (
    SELECT  store_code,
            package_dish_code,
            ds,
            adb_time,
            forecast_qty AS baseline_qty
    FROM alg_prd.dwd_forecast_package_model_new_revise_di
    WHERE ds > '20260601'
      AND adb_time = REPLACE(
            CAST(
                DATE_SUB(TO_DATE(ds, 'yyyymmdd'), -CAST(${forecast_gap} AS INT)) AS STRING
            ),
            '-',
            ''
      )
),

table1 AS (
    SELECT  REPLACE(col0, '-', '') AS forecast_date,
            store_code,
            package_dish_code,
            store_name,
            package_dish_name,
            forecast_horizon_days,
            single_pred,
            single_pred_calibrated,
            single_pred_blend_calibrated,
            ds AS adb_time
    FROM alg_prd.src_package_forecast
    WHERE ds >= '20260601'
      AND REPLACE(col0, '-', '') = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
      )
)

SELECT  t.forecast_date AS ds,

        ROUND(
            SUM(ABS(COALESCE(b.baseline_qty, 0) - COALESCE(r.pos_cnt, 0)))
            / NULLIF(SUM(COALESCE(r.pos_cnt, 0)), 0),
            4
        ) AS baseline_bias,

        ROUND(
            SUM(ABS(COALESCE(t.single_pred, 0) - COALESCE(r.pos_cnt, 0)))
            / NULLIF(SUM(COALESCE(r.pos_cnt, 0)), 0),
            4
        ) AS single_pred_bias,

        ROUND(
            SUM(ABS(COALESCE(t.single_pred_calibrated, 0) - COALESCE(r.pos_cnt, 0)))
            / NULLIF(SUM(COALESCE(r.pos_cnt, 0)), 0),
            4
        ) AS single_pred_calibrated_bias,

        ROUND(
            SUM(ABS(COALESCE(t.single_pred_blend_calibrated, 0) - COALESCE(r.pos_cnt, 0)))
            / NULLIF(SUM(COALESCE(r.pos_cnt, 0)), 0),
            4
        ) AS single_pred_blend_calibrated_bias,

        COUNT(1),
        SUM(pos_cnt) AS real_sum,
        SUM(baseline_qty) AS bas_sum,
        SUM(single_pred_blend_calibrated) AS new_sum

FROM table1 t
LEFT JOIN real_sale r
    ON t.store_code = r.store_code
   AND t.package_dish_code = r.package_dish_code
   AND t.forecast_date = r.ds
LEFT JOIN baseline_for b
    ON t.store_code = b.store_code
   AND t.package_dish_code = b.package_dish_code
   AND t.forecast_date = b.adb_time
WHERE t.forecast_horizon_days = 2
  AND pos_cnt > 0 
  and t.forecast_date >20260610
GROUP BY t.forecast_date
ORDER BY t.forecast_date desc
;


----
    SELECT  ds,REPLACE(col0, '-', '') AS forecast_date,
            SUM(single_pred_blend_calibrated)
    FROM alg_prd.src_package_forecast
    WHERE ds >= '20260601'
    --   AND REPLACE(col0, '-', '') = REPLACE(
    --         CAST(
    --             DATE_SUB(
    --                 TO_DATE(ds, 'YYYYMMDD'),
    --                 -CAST(${forecast_gap} AS INT)
    --             ) AS STRING
    --         ),
    --         '-',
    --         ''
    --   )
      GROUP BY ds,
        REPLACE(col0, '-', '');


------ 套餐 菜分析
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
        where ds >= '20260601'
          and source = 'lgbm3' and replace(substr(adb_time, 1, 10), '-', '') = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -2) as string), '-', '')
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
       and a.ds = b.ds

    left join (
        select store_code,
            package_dish_code,
            dish_unicode,adb_time,max(real_qty) as real_qty from(
        select
            DISTINCT 
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds >= '20260601') GROUP BY    store_code,
            package_dish_code,
            dish_unicode,adb_time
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
        where ds >= '20260601'
          and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -2) as string), '-', '')
    ) d
        on a.store_code = d.store_code
       and a.package_dish_code = d.package_dish_code
       and a.dish_unicode = d.dish_unicode
       and a.adb_time = d.adb_time
       and a.ds = d.ds

    where a.ds >= '20260601'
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
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3",
    SUM(for2_qty) as new_qty,
    sum(for3_qty) as v1_qty,
    sum(rel_qty) as real_qty
from uat.package_forecast_contrast0323
where adb_time>=20260601 and for2_qty is not NULL  and for3_qty is not NULL  GROUP BY adb_time
 ;
--
select
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3",
    SUM(for2_qty) as new_qty,
    sum(for3_qty) as v1_qty,
    sum(rel_qty) as real_qty
from uat.package_forecast_contrast0323
where adb_time>=20260601 and for2_qty is not NULL and rel_qty is not NULL  and for3_qty is not NULL 
 ;

---
SELECT store_code,package_dish_code,dish_unicode,adb_time,COUNT(1) 
FROM uat.package_forecast_contrast0323 GROUP BY  store_code,package_dish_code,dish_unicode,adb_time HAVING COUNT(1)>1;
---
SELECT COUNT(1) FROM uat.package_forecast_contrast0323;


---
WITH  table1 as(
SELECT *, abs(for2_qty - for3_qty) as dif1 FROM uat.package_forecast_contrast0323)
select * from table1 ORDER BY dif1 DESC;

----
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
        where ds >= '20260601'
          and source = 'lgbm3' and replace(substr(adb_time, 1, 10), '-', '') = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -1) as string), '-', '')
        and store_code='127542' and package_dish_code='1000001378' and dish_unicode='60001'
        and replace(substr(adb_time, 1, 10), '-', '') = 20260614;




















--
SELECT DISTINCT  *
FROM uat.package_forecast_contrast0323 where store_code='127542' and package_dish_code='1000000828'
and dish_unicode='1010466' and adb_time='20260602';
--
select
    adb_time,
    sum(rel_qty) real_qty,
    sum(for2_qty) lgbm3_qty,
    SUM(for3_qty) as f3,
    COUNT(1)
from uat.package_forecast_contrast0323
group by adb_time
order by adb_time desc;
---
select COUNT(1) from uat.package_forecast_contrast0323;

--
select * from uat.package_forecast_contrast0323;

---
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
        where ds = '20260610'
          and source = 'lgbm3';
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
        where ds = '20260610'
          and source = 'lgbm2';

-----
create table uat.package_dish_forecast1 as 
select
    coalesce(a.store_code,b.store_code) store_code,
    coalesce(a.package_dish_code,b.package_dish_code) package_dish_code,
    coalesce(a.dish_unicode,b.dish_unicode) dish_unicode,
    coalesce(
        replace(substr(a.adb_time,1,10),'-',''),
        replace(substr(b.adb_time,1,10),'-','')
    ) adb_time,

    a.forecast_qty as lgbm2_qty,
    b.forecast_qty as lgbm3_qty,

    b.forecast_qty-a.forecast_qty diff
from
(
    select *
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
    where ds='20260615'
      and source='lgbm2'
) a
full join
(
    select *
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
    where ds='20260615'
      and source='lgbm3'
) b
on a.store_code=b.store_code
and a.package_dish_code=b.package_dish_code
and a.dish_unicode=b.dish_unicode
and replace(substr(a.adb_time,1,10),'-','')
    =replace(substr(b.adb_time,1,10),'-','');
---
SELECT * from uat.package_dish_forecast1;
---
select COUNT(1) from uat.package_dish_forecast1;

--
select
    count(*) total_cnt,

    sum(case when lgbm2_qty=lgbm3_qty then 1 else 0 end) same_cnt,

    avg(abs(nvl(lgbm3_qty,0)-nvl(lgbm2_qty,0))) avg_diff,

    sum(nvl(lgbm2_qty,0)) sum_lgbm2,

    sum(nvl(lgbm3_qty,0)) sum_lgbm3
from uat.package_dish_forecast1;



----
 select
        store_code,
        package_dish_code,
        dish_unicode,
        ds as adb_time,
        COUNT(1)
    from (select distinct *
    from alg_prd.dwd_pg_regularly_task_di
    where ds >= '20260601')
    GROUP BY store_code,
        package_dish_code,
        dish_unicode,
        ds  HAVING COUNT(1)>1;


----
 select
       DISTINCT  *
    from alg_prd.dwd_pg_regularly_task_di
    where ds = 20260601 and store_code='127542'
    and package_dish_code='1000000808' and dish_unicode='60006';
    

--
DROP TABLE IF EXISTS alg_prd.package_analysis_0713;



CREATE TABLE alg_prd.package_analysis_0713b
LIFECYCLE 30 AS

WITH store_map AS (
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

real_sale AS (
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        st.dish_code AS package_dish_code,
        st.ds,
        COUNT(DISTINCT st.pos_id) AS pos_cnt
    FROM edw_prd.dwd_trd_order_di st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds >= ${start_day}
      AND st.dish_type = '4'
      AND st.pos_id IN (
          SELECT pos_id
          FROM edw_prd.dwd_trd_pos_bill_di
          WHERE ds >= ${start_day}
            AND pay_status = '2'
      )
    GROUP BY
        COALESCE(sm.store_new_code, st.store_code),
        st.dish_code,
        st.ds
),

baseline_for AS (
    SELECT
        store_code,
        package_dish_code,
        ds,
        adb_time,
        forecast_qty AS baseline_qty
    FROM alg_prd.dwd_forecast_package_model_new_revise_di
    WHERE ds > '20260601'
      AND adb_time = REPLACE(
          CAST(
              DATE_SUB(
                  TO_DATE(ds, 'yyyymmdd'),
                  -CAST(${forecast_gap} AS INT)
              ) AS STRING
          ),
          '-',
          ''
      )
),

table1 AS (
    SELECT
        REPLACE(col0, '-', '') AS forecast_date,
        store_code,
        package_dish_code,
        store_name,
        package_dish_name,
        forecast_horizon_days,
        single_pred,
        single_pred_calibrated,
        single_pred_blend_calibrated,
        ds AS adb_time
    FROM alg_prd.src_package_forecast
    WHERE ds >= '20260601'
      AND REPLACE(col0, '-', '') = REPLACE(
          CAST(
              DATE_SUB(
                  TO_DATE(ds, 'yyyymmdd'),
                  -CAST(${forecast_gap} AS INT)
              ) AS STRING
          ),
          '-',
          ''
      )
)

SELECT
    t.forecast_date AS ds,
    t.adb_time,

    t.store_code,
    t.store_name,

    t.package_dish_code,
    t.package_dish_name,

    t.forecast_horizon_days,

    COALESCE(r.pos_cnt, 0) AS real_qty,
    COALESCE(b.baseline_qty, 0) AS baseline_qty,

    COALESCE(t.single_pred, 0) AS single_pred,
    COALESCE(t.single_pred_calibrated, 0) AS single_pred_calibrated,
    COALESCE(
        t.single_pred_blend_calibrated,
        0
    ) AS single_pred_blend_calibrated

FROM table1 t

LEFT JOIN real_sale r
    ON t.store_code = r.store_code
   AND t.package_dish_code = r.package_dish_code
   AND t.forecast_date = r.ds

LEFT JOIN baseline_for b
    ON t.store_code = b.store_code
   AND t.package_dish_code = b.package_dish_code
   AND t.forecast_date = b.adb_time

WHERE t.forecast_horizon_days = 2
  AND COALESCE(r.pos_cnt, 0) > 0
  AND t.forecast_date > '20260610'
;

--
select * from alg_prd.package_analysis_0713b;
SELECT COUNT(1) from alg_prd.package_analysis_0713b;