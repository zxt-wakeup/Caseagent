--odps sql 
--********************************************************************--
--创建时间:2026-03-23 15:38:14
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
 WHERE ds = '20260322' 
 AND source = 'lgbm2';



 ---
 with table1 as (
 SELECT
  *
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260330' and template_type = '兑换券' and dish_code is not null)
 select * from table1 a where  not EXISTS (select 1  FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di b
 WHERE ds = '20260330' 
 AND source = 'lgbm2'  and a.store_code = b.store_code and a.dish_code = b.package_dish_code)
 ;
---


---
 SELECT
  *
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260322' and template_type = '兑换券' and dish_code is not null and dish_code='90002005' and store_code='100644';
 ---

 
 ---
SELECT  *
FROM    alg_prd.dwd_forecast_dish_package_feature_df
WHERE   dayss = '20260322'and ds='20260322' and store_code='100644' and dish_code='90002005'
;

---
 ----- 在线商品表
SELECT
 *
 FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260330' and dish_code='1000001252';

 ---
  SELECT
  *
 FROM alg_prd.dwd_pg_regularly_task_di
    where ds >= ${month_2} and  package_dish_code='90002005';

---
SELECT *
    FROM udi.ods_ipms_wf_task_record_df 
    WHERE ds = '20260330'
        and dish_code='1000001252'
        AND shop_name LIKE '%北京六店%';
        --AND REPLACE(SUBSTR(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)),1,10),'-','') >= '${bizdate_1}';;
---
SELECT *
    FROM udi.ods_ipms_wf_task_record_df 
        LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
    WHERE ds = '20260330'
        AND task_type IN ('20','SC24')
        AND nation_code IN ('CN','CHN')
        AND dr = 'N'
        AND product_name NOT LIKE '%测试%' and dish_code='1000001252' and shop_name LIKE '%北京六店%'
;
---
SELECT
  MIN(adb_time),MAX(adb_time)
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_di
 WHERE ds = '20260322' 
 AND source = 'lgbm2';


 --- 预测值 T+1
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
 WHERE ds = '20260322' 
 AND source = 'lgbm' and adb_time = replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), -1) as STRING ),'-','');

--- abd_time= ds，当天实际销量
   SELECT
  store_code,package_dish_code,dish_unicode,adb_time,real_qty
 FROM alg_prd.dwd_pg_regularly_task_di
    where ds='20260322';


--- 旧模型预测结果
-- 预测值 T+1
create table uat.tk_ana_linshi_pkg_0322 as
with table1 as (
    select
        store_code,
        package_dish_code,
        dish_unicode,
        adb_time,
        forecast_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di a
    where ds > '20260318'
      and source = 'lgbm'
      and adb_time = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -1) as string), '-', '')
      and EXISTS ()
    group by
        store_code,
        package_dish_code,
        dish_unicode,
        adb_time,
        forecast_qty
)
select *
from table1
;

-- adb_time = ds，当天实际销量
with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        b.real_qty,
        a.forecast_qty,
        nvl(b.real_qty, 0) as rel_qty
    from uat.tk_ana_linshi_pkg_0322 a
    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds > '20260318'
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
)
select adb_time,
    sum(abs(rel_qty - forecast_qty)) / sum(rel_qty) as "综合偏差",
    sum(if(abs(rel_qty - forecast_qty) > 5 and abs(rel_qty - forecast_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合case"
from table1 GROUP BY adb_time
;

---
drop TABLE if EXISTS uat.tk_ana_linshi_pkg_0322a;
create table uat.tk_ana_linshi_pkg_0322a as
with table1 as (
    select
        store_code,
        package_dish_code,
        dish_unicode,
        replace(substr(adb_time,1,10),'-','') as adb_time,
        forecast_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
    where ds > '20260318'
      and source = 'lgbm2'
      and replace(substr(adb_time,1,10),'-','') = replace(cast(date_sub(to_date(ds, 'yyyymmdd'), -1) as string), '-', '')
    group by
        store_code,
        package_dish_code,
        dish_unicode,
        adb_time,
        forecast_qty
)
select *
from table1
;

-- adb_time = ds，当天实际销量
with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        b.real_qty,
        a.forecast_qty,
        nvl(b.real_qty, 0) as rel_qty
    from uat.tk_ana_linshi_pkg_0322a a
    left join (
        select
            store_code,
            package_dish_code,
            dish_unicode,
            ds as adb_time,
            real_qty
        from alg_prd.dwd_pg_regularly_task_di
        where ds > '20260318'
    ) b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
)
select adb_time,
    sum(abs(rel_qty - forecast_qty)) / sum(rel_qty) as "综合偏差",
    sum(if(abs(rel_qty - forecast_qty) > 5 and abs(rel_qty - forecast_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合case"
from table1 GROUP BY adb_time
;


----
 select
    ds,replace(substr(adb_time,1,10),'-','') as adb_time
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di
    where ds > '20260318'
      and source = 'lgbm2'
     GROUP BY ds,adb_time;


---
drop table if exists uat.package_forecast_contrast0323;
CREATE TABLE IF NOT EXISTS uat.package_forecast_contrast0323 as 

with table1 as (
    select
        a.store_code,
        a.package_dish_code,
        a.dish_unicode,
        a.adb_time,
        nvl(c.real_qty, 0) as rel_qty,
        a.forecast_qty as for_qty,
        nvl(b.forecast_qty, 0) as for2_qty
    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di a
    left join (select store_code,
                    package_dish_code,
                    dish_unicode,
                    replace(substr(adb_time,1,10),'-','') as adb_time,
                    forecast_qty,
                    calc_log,
                    version,
                    ds,
                    source
                    from alg_prd.dwd_forecast_dish_package_model_new_hzy_di where ds>0 and source = 'lgbm2') b
        on a.store_code = b.store_code
       and a.package_dish_code = b.package_dish_code
       and a.dish_unicode = b.dish_unicode
       and a.adb_time = b.adb_time
       and a.ds = b.ds
       and b.source = 'lgbm2'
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
    where a.ds >= '20260228'
      and a.source = 'lgbm'
      and a.adb_time = replace(cast(date_sub(to_date(a.ds, 'yyyymmdd'), -1) as string), '-', '')
      and b.store_code is not NULL 
)
select * from table1
;

----
select COUNT(1) from uat.package_forecast_contrast0323;
select adb_time,COUNT(1) from uat.package_forecast_contrast0323 GROUP BY adb_time;


----
-- select adb_time,
--     sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
--     sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
--     sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
--     sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen"
-- from  uat.package_forecast_contrast0323 GROUP BY adb_time
-- ;
--
----
select 
    adb_time,
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen"
from  uat.package_forecast_contrast0323
GROUP BY adb_time
;


--- 套餐预测后处理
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
 WHERE ds = '20260322' 
 AND source = 'lgbm2';

---
SELECT COUNT(1) from  alg_prd.dwd_forecast_dish_sale_model_di
where ds>0 and source='lgbm_package' and ds = '20250129';



----
  select
        store_code,
        dish_code as package_dish_code,
        min(sold_start_time,use_start_date) as sold_start_time, -- datetime格式
        max(sold_ent_time,use_end_date) as sold_ent_time,
        days_of_week, -- 周几不能核销 例如 '6,7'
        date_list --几号不能使用 形如'"2026-03-01","2026-03-07","2026-03-08","2026-03-14","2026-03-15","2026-03-21","2026-03-22"
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df  -- 回抽的一份算法的 每日10点
    where ds =${bizdate}
      and template_type = '兑换券'
      and dish_code is not null;

---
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

 ----
 SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  source,
  ds
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260324';

 --
 SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  ds,
  model
 FROM alg_prd_dev.ads_forecast_dish_sale_evaluation_di
 WHERE ds = '20260401' 
 AND model = 'final' order by forecast_qty DESC ;

 ---
 SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  source,
  ds
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260324';

 ---
 SELECT a.store_code
                   ,a.dish_unicode
                   ,a.forecast_date
                   --,a.forecast_qty
                   ,CASE WHEN b.weight IS NULL THEN a.forecast_qty
                           ELSE NVL(b.weight,1) * a.forecast_qty
                    END AS forecast_qty
                    ,b.weight
                    ,a.forecast_qty f1
                   ,a.source
                   --,a.calc_log
                   ,CASE WHEN b.weight IS NULL THEN a.calc_log
                           ELSE a.calc_log || ' 手动权重buffer为：' || b.weight || ',原始预测值为：' || a.forecast_qty
                                           || '修正预测值为：' || NVL(b.weight,1) * a.forecast_qty
                       END AS calc_log
                   ,a.version
            FROM alg_prd_dev.dwd_forecast_dish_sale_model_di AS a
            LEFT JOIN alg_prd.ods_forecast_dish_manual_df AS b --添加手动权重buffer
                ON a.store_code = b.store_code
                AND a.dish_unicode = b.dish_unicode
                AND a.forecast_date >= b.start_ds
                AND a.forecast_date <= b.end_ds
                AND b.ds = MAX_PT('alg_prd.ods_forecast_dish_manual_df')
                AND is_er = 'Y'
            WHERE a.ds = '${bizdate}'
            AND a.source IN ('lgbm_stats','lgbm_hist','pocket','holiday','lgbm_package','dish_new_v2')--,'dish_new'
            AND a.forecast_qty IS NOT NULL ORDER BY a.forecast_qty DESC;
            --AND a.store_code = '100644';

----
SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  ds,
  model
 FROM alg_prd_dev.ads_forecast_dish_sale_evaluation_di
 WHERE ds = '20260401' 
 AND model = 'final';


 --- 套餐预测结果对比
 SELECT
  forecast_date,count(DISTINCT dish_unicode) as c1,sum(forecast_qty) as c2
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260331' GROUP BY forecast_date;
 ---
  SELECT
  forecast_date,count(DISTINCT dish_unicode) as c1,sum(forecast_qty) as c2
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260331' GROUP BY forecast_date;
 --
 SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  source,
  ds
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260331' and store_code='100644';

 --
  SELECT
  store_code
 FROM alg_prd_dev.dws_forecast_dish_sale_result_di
 WHERE ds = '20260331' 
 and store_code in (select store_old_code FROM udi.manual_feishu_jm_store_mapping)

 GROUP BY store_code;
 ---
  SELECT
  store_code
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20260331' 
and store_code in (select store_new_code FROM udi.manual_feishu_jm_store_mapping)
 GROUP BY store_code;
 ---
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping;
    
---
select * from 
alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
where ds='20260331'
and store_code in (select store_new_code FROM udi.manual_feishu_jm_store_mapping)
;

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

select
    sum(abs(rel_qty - for_qty)) / sum(rel_qty) as "综合偏差o",
    sum(abs(rel_qty - for2_qty)) / sum(rel_qty) as "综合偏差n",
    sum(abs(rel_qty - for3_qty)) / sum(rel_qty) as "综合偏差v3",

    sum(if(rel_qty > 0 and abs(rel_qty - for_qty) > 5 and abs(rel_qty - for_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合caseo",
    sum(if(rel_qty > 0 and abs(rel_qty - for2_qty) > 5 and abs(rel_qty - for2_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casen",
    sum(if(rel_qty > 0 and abs(rel_qty - for3_qty) > 5 and abs(rel_qty - for3_qty) / rel_qty > 0.2, 1, 0)) / count(1) as "综合casev3"
from uat.package_forecast_contrast0323
where adb_time>=20260323
;

---
select * from uat.package_forecast_contrast0323
where adb_time='20260401' and for2_qty!=for3_qty;

---
WITH recommend_by_yy AS (
    -- 运营推荐量
    SELECT
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8) AS calc_date,
        SUM(NVL(a.recommend, 0) * NVL(b.spec_proportion, 1)) AS yy_recommend
    FROM (
        SELECT
            data_id,
            recommend,
            ds
        FROM argo_2.dwd_seal_stock_extract_check_df_transfer
        WHERE SUBSTR(ds, 1, 8) >= '20260403'
          AND SUBSTR(ds, 1, 8) <= '20260420'
          AND SUBSTR(ds, 9, 2) IN ('10', '17')
          AND check_status = '2'
          AND type IN ('experiment02', 'experiment01', 'cutorder', 'vegetable')
          AND status IN ('0', '3')
    ) a
    LEFT JOIN (
        SELECT DISTINCT
            data_id,
            shop_id,
            material_code,
            spec_proportion
        FROM argo_2.ads_algo_material_recommend_check_df
        WHERE SUBSTR(ds, 1, 8) >= '20260403'
          AND SUBSTR(ds, 1, 8) <= '20260420'
    ) b
        ON a.data_id = b.data_id
    GROUP BY
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8)
)

SELECT
    SUM(IF(yy.yy_recommend-sso.calc_date_real_order_label>5 AND (yy.yy_recommend-sso.calc_date_real_order_label)/sso.calc_date_real_order_label>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(sso.calc_date_real_order_label-yy.yy_recommend>5 AND (sso.calc_date_real_order_label-yy.yy_recommend)/sso.calc_date_real_order_label>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(sso.calc_date_real_order_label-yy.yy_recommend)>5 AND ABS(sso.calc_date_real_order_label-yy.yy_recommend)/sso.calc_date_real_order_label>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM argo_2.ads_algo_material_recommend_check_df a
INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
    ON a.store_code = sso.store_code
   AND a.shop_id = sso.shop_id
   AND a.parent_category_id = sso.parent_category_id
   AND a.material_code = sso.material_code
   AND sso.ds = CONCAT(
       REPLACE(
           CAST(DATE_SUB(TO_DATE(SUBSTR(a.ds, 1, 8), 'yyyymmdd'), 1) AS STRING),
           '-',
           ''
       ),
       '10'
   )
LEFT JOIN recommend_by_yy yy
    ON a.shop_id = yy.shop_id
   AND a.material_code = yy.material_code
   AND SUBSTR(a.ds, 1, 8) = yy.calc_date

WHERE a.ds >= '2026040311'
  AND a.ds <= '2026042011'
  AND SUBSTR(a.ds, 9, 2) = '11'
  and yy.yy_recommend is not NULL  and sso.calc_date_real_order_label is not NULL;