--odps sql 
--********************************************************************--
--创建时间:2026-04-24 23:13:47
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
--- 
set odps.sql.type.system.odps2 = true;

--- 
drop table if exists uat.material_sale_middle_1;
create table uat.material_sale_middle_1 LIFECYCLE 7 as 
WITH details AS
 (SELECT a.shop_id,
         a.material_code,
         a.busi_date AS ds,
         ABS(a.change_amount) AS sale_quantity,
         c.date_attribute
    FROM argo_2.dws_chain_scm_material_change_record_df a
    LEFT ANTI
    JOIN alg_prd.ods_black_list_day b
      ON b.ds = a.busi_date
     AND b.source in ('manual', 'low_sale', 'cp')
     AND b.store_code = '*'
     AND b.category = '*'
     AND b.dish_code = '*'

    LEFT JOIN (
        SELECT 
            TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day
            ,date_attribute
            ,sales_blacklist
        FROM 
            argo_2.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df'))c 
      ON c.use_date = a.busi_date
    LEFT JOIN argo_2.dws_algo_new_material_sale_trend_df d
      ON d.ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')
     AND d.pos_store_id = a.shop_id
     AND d.material_code = a.material_code
    LEFT JOIN 
    (select * from 
        argo_2.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%' and is_new='0'
    )e
    ON a.shop_id = e.pos_store_id and a.material_code=e.material_code
   WHERE a.ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
     AND a.change_type = 'REDUCE_SALE'
     AND TO_DATE(a.busi_date, 'yyyymmdd') BETWEEN
         TO_DATE('${today-42}', 'yyyymmdd') AND
         TO_DATE('${today}', 'yyyymmdd')
    AND (e.material_code is NULL 
        OR ABS(NVL(change_amount,0))/e.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=e.sales_threshold_2) 
 )
 SELECT * from details
 ;
select shop_id,avg_hight_dailysales from argo_2.ads_algo_material_avg_dailysales_fix_df_copy
where ds='20260423'
ORDER BY shop_id,material_code;

---
select  shop_id,avg_hight_dailysales from argo_2.ads_algo_material_avg_dailysales_fix_df
where ds='20260423'
ORDER BY shop_id,material_code;


---
select * from uat.material_sale_middle_1;
--- 


---  实际销量
select shop_id,material_code,ds,sale_quantity,date_attribute
from  uat.material_sale_middle_1;
---



---  
WITH copy_t AS (
    SELECT
        shop_id,
        material_code,
        avg_hight_dailysales
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df_copy
    WHERE ds = '20260423'
),
prod_t AS (
    SELECT
        shop_id,
        material_code,
        avg_hight_dailysales
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df
    WHERE ds = '20260423'
)
SELECT
    COALESCE(c.shop_id, p.shop_id) AS shop_id,
    COALESCE(c.material_code, p.material_code) AS material_code,

    c.avg_hight_dailysales AS copy_avg_hight_dailysales,
    p.avg_hight_dailysales AS prod_avg_hight_dailysales,

    CASE
        WHEN c.shop_id IS NULL THEN '只在正式表存在'
        WHEN p.shop_id IS NULL THEN '只在copy表存在'
        WHEN c.avg_hight_dailysales <> p.avg_hight_dailysales THEN '字段值不一致'
        ELSE '一致'
    END AS compare_result

FROM copy_t c
FULL OUTER JOIN prod_t p
    ON c.shop_id = p.shop_id
   AND c.material_code = p.material_code

WHERE
    c.shop_id IS NULL
    OR p.shop_id IS NULL
    OR c.avg_hight_dailysales <> p.avg_hight_dailysales

ORDER BY
    shop_id,
    material_code;
---

---
WITH copy_t AS (
    SELECT
        shop_id,
        material_code,
        avg_hight_dailysales,
        avg_low_dailysales,
        ds
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df_copy
    WHERE ds > 0
),
prod_t AS (
    SELECT
        shop_id,
        material_code,
        avg_hight_dailysales,
        avg_low_dailysales,
        ds
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df
    WHERE ds > 0
),
base AS (
    SELECT
        a.shop_id,
        a.material_code,
        a.ds,
        c.ds as p_day,
        a.sale_quantity,
        a.date_attribute,

        CASE
            WHEN a.date_attribute = 2 THEN c.avg_low_dailysales
            WHEN a.date_attribute = 1 THEN c.avg_hight_dailysales
        END AS ref_copy,

        CASE
            WHEN a.date_attribute = 2 THEN p.avg_low_dailysales
            WHEN a.date_attribute = 1 THEN p.avg_hight_dailysales
        END AS ref_prod

    FROM uat.material_sale_middle_1 a
    LEFT JOIN copy_t c
        ON a.shop_id = c.shop_id
       AND a.material_code = c.material_code
       and a.ds = replace(cast(date_sub(to_date(c.ds, 'yyyymmdd'), -1) as string), '-', '')
    LEFT JOIN prod_t p
        ON a.shop_id = p.shop_id
       AND a.material_code = p.material_code
       and a.ds = replace(cast(date_sub(to_date(p.ds, 'yyyymmdd'), -1) as string), '-', '')
)




SELECT
    date_attribute,
    SUM(sale_quantity) AS actual_total,
    COUNT(1) as cnt1,
    SUM(ABS(sale_quantity - ref_copy)) AS copy_abs_diff,
    SUM(ABS(sale_quantity - ref_prod)) AS prod_abs_diff,

    SUM(ABS(sale_quantity - ref_copy)) / SUM(sale_quantity) AS copy_bias_rate,
    SUM(ABS(sale_quantity - ref_prod)) / SUM(sale_quantity) AS prod_bias_rate

FROM base a
WHERE sale_quantity > 0 and p_day is not NULL 
and EXISTS (select 1  FROM argo_2.ads_algo_material_recommend_check_df b
 WHERE ds = '2026042515' and a.shop_id =b.shop_id 
        and a.material_code = b.material_code)
  AND ref_copy IS NOT NULL
  AND ref_prod IS NOT NULL
  and material_code not in (
3013456,3013659,3013660,3013722,3024557,3024771,3026437,3027105,
3027471,3028278,3028474,3028940,3029089,3711638,3720121,3720122,
3728248,3728411,3728412,3728446,3728448,3728776,3728800,3728876,
3728956,3729183,3729237,4005824,4025765,4025985,4041180,4043768,
4049799,4049890,4051060,4051152,4051153,4051750,4052317,4053206,
4053207,4054621,4054622,4054743,4055231,4055769,4055771,4055778,
4055925,4056372,4056771,4058069,4058491,4058686,4058833,4058949,
4058981,4059422,4059551,4059619,4059658,4059659,4059716,4059720,
4059752,4059768,4059774,4059779,4060236,4060237,4060389,4060390,
4060435,4060522,4060653,4060654,4060840,4060842,4060844,4061129,
4061551,4061611,4061966,4061968,4061969,4061986,4062207,4062208,
4062278,4062551,4062563,4062743,4062892,4063659,4063939,4063996,
4064474,4064619,4117139,4702345,4708299,4768601,3029593,3013770,
3030245,3729356,3029663,4063561,4063560
)
  GROUP BY date_attribute;


  ---

select avg(diff_avg_hight_dailysales),avg(diff_avg_low_dailysales) from(
SELECT
    COALESCE(dev.shop_id, prd.shop_id) AS shop_id,
    COALESCE(dev.material_code, prd.material_code) AS material_code,

    COALESCE(dev.shop_name, prd.shop_name) AS shop_name,
    COALESCE(dev.material_name, prd.material_name) AS material_name,

    prd.avg_hight_dailysales AS old_avg_hight_dailysales,
    dev.avg_hight_dailysales AS new_avg_hight_dailysales,
    dev.avg_hight_dailysales - prd.avg_hight_dailysales AS diff_avg_hight_dailysales,

    prd.avg_low_dailysales AS old_avg_low_dailysales,
    dev.avg_low_dailysales AS new_avg_low_dailysales,
    dev.avg_low_dailysales - prd.avg_low_dailysales AS diff_avg_low_dailysales,

    CASE
        WHEN prd.shop_id IS NULL THEN '新增'
        WHEN dev.shop_id IS NULL THEN '减少'
        WHEN NVL(dev.avg_hight_dailysales, -999999999) <> NVL(prd.avg_hight_dailysales, -999999999)
          OR NVL(dev.avg_low_dailysales, -999999999) <> NVL(prd.avg_low_dailysales, -999999999)
        THEN '有差异'
        ELSE '无差异'
    END AS diff_type

FROM
(
    SELECT *
    FROM alg_prd_dev.ads_algo_material_avg_dailysales_fix_df
    WHERE ds = 20260426
      AND avg_hight_dailysales IS NOT NULL
) dev
FULL OUTER JOIN
(
    SELECT *
    FROM alg_prd.ads_algo_material_avg_dailysales_fix_df
    WHERE ds = 20260426
      AND avg_hight_dailysales IS NOT NULL
) prd
ON dev.shop_id = prd.shop_id
AND dev.material_code = prd.material_code
WHERE
    prd.shop_id IS NULL
    OR dev.shop_id IS NULL
    OR NVL(dev.avg_hight_dailysales, -999999999) <> NVL(prd.avg_hight_dailysales, -999999999)
    OR NVL(dev.avg_low_dailysales, -999999999) <> NVL(prd.avg_low_dailysales, -999999999))
;



----
SELECT
store_code,
dish_unicode,
forecast_date,
forecast_qty,
calc_log,
version,
source
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = '20260501'
AND forecast_date = REPLACE(CAST(DATE_SUB(TO_DATE(ds, 'YYYYMMDD'), -2) AS STRING), '-', '')
and dish_unicode like "%pg%";


---
drop table argo_2_dev.src_oss_muti_model_forecast_end;
CREATE TABLE IF NOT EXISTS argo_2_dev.src_oss_muti_model_forecast_end(
	anchor_ds STRING,
	 target_ds STRING,
	 store_code STRING,
	 dish_unicode STRING,
	 model_pred DOUBLE 
) 
PARTITIONED BY (ds STRING,type string) STORED AS aliorc 
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='新堂食菜品预测结果表') 
LIFECYCLE 3650;

--
SELECT
  anchor_ds,
  target_ds,
    COUNT(1)
 FROM argo_2.src_oss_muti_model_forecast_end
 WHERE ds = '20260511' 
 AND type = 'high' GROUP BY   anchor_ds,
  target_ds;

  --
  SELECT
*
 FROM argo_2.src_oss_muti_model_forecast_end a 
 WHERE ds = '20260511' and a.dish_unicode is not null
 AND type = 'low'  and EXISTS (
     select 1 from  argo_2.src_oss_muti_model_forecast_end b
 WHERE b.ds = '20260511' 
 AND b.type = 'high' and a.store_code = b.store_code and a.dish_unicode = b.dish_unicode 
 );

 --
 SELECT
  COUNT(1)
 FROM argo_2.src_oss_muti_model_forecast_end
 WHERE ds = '20260511' and dish_unicode is  not NULL and 
 dish_unicode !='';




 ---
 select item_ipms_sku_code    
 FROM udi.src_yx_dws_biz_item_status_f_di  
 WHERE ds = max_pt('udi.src_yx_dws_biz_item_status_f_di')
  GROUP BY item_ipms_sku_code;
 --
 SELECT
  COUNT(1)
 FROM alg_prd.ods_takeaway_forecast_dish_di
 WHERE ds = '20260514' and dish_unicode not in (select item_ipms_sku_code FROM ( select item_ipms_sku_code    
 FROM udi.src_yx_dws_biz_item_status_f_di  
 WHERE ds = max_pt('udi.src_yx_dws_biz_item_status_f_di')
  GROUP BY item_ipms_sku_code)) ;

---

WITH wm AS (
    SELECT a.shop_id as pos_store_id,
        st.store_code
        ,dish_code
        ,dish_short_code AS dish_unicode
        ,MAX(dish_name) AS dish_name
    FROM (
        select *
        from argo_2.src_takeaway_scm_pos_order_consume_di
        where ds <= '${bizdate}' AND ds >= '${bizdate_14}'
    ) AS a
    JOIN (
        select *
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    )  AS st
    ON a.shop_id = st.pos_store_id
    WHERE EXISTS(
        SELECT 1
        FROM udi.src_yx_dws_biz_item_status_f_di AS b 
        WHERE b.ds = max_pt('udi.src_yx_dws_biz_item_status_f_di')
        --AND a.state_date = a.ds
        AND b.shelf_status <> '下架'
        AND (b.shop_code = st.sap_store_id
            OR b.sap_shop_code = st.sap_store_id)
        AND (a.dish_code = b.item_ipms_code or a.dish_short_code = b.item_ipms_sku_code)
        and 1=1
    )
    GROUP BY a.shop_id
        ,st.store_code
        ,dish_code
        ,dish_short_code
)
SELECT COUNT(1) from wm;

--
WITH wm AS (
    SELECT
        a.shop_id AS pos_store_id,
        st.store_code,
        a.dish_code,
        a.dish_short_code AS dish_unicode,
        MAX(a.dish_name) AS dish_name
    FROM argo_2.src_takeaway_scm_pos_order_consume_di a
    JOIN argo_2.ads_algo_gyl_base_organization_day_df st
        ON a.shop_id = st.pos_store_id
       AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    JOIN udi.src_yx_dws_biz_item_status_f_di b
        ON b.ds = MAX_PT('udi.src_yx_dws_biz_item_status_f_di')
       AND b.shelf_status <> '下架'
       AND (
            b.shop_code = st.sap_store_id
            OR b.sap_shop_code = st.sap_store_id
       )
       AND a.dish_code = b.item_ipms_code
    WHERE a.ds <= '${bizdate}'
      AND a.ds >= '${bizdate_14}'
    GROUP BY
        a.shop_id,
        st.store_code,
        a.dish_code,
        a.dish_short_code

    UNION

    SELECT
        a.shop_id AS pos_store_id,
        st.store_code,
        a.dish_code,
        a.dish_short_code AS dish_unicode,
        MAX(a.dish_name) AS dish_name
    FROM argo_2.src_takeaway_scm_pos_order_consume_di a
    JOIN argo_2.ads_algo_gyl_base_organization_day_df st
        ON a.shop_id = st.pos_store_id
       AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    JOIN udi.src_yx_dws_biz_item_status_f_di b
        ON b.ds = MAX_PT('udi.src_yx_dws_biz_item_status_f_di')
       AND b.shelf_status <> '下架'
       AND (
            b.shop_code = st.sap_store_id
            OR b.sap_shop_code = st.sap_store_id
       )
       AND a.dish_short_code = b.item_ipms_sku_code
    WHERE a.ds <= '${bizdate}'
      AND a.ds >= '${bizdate_14}'
    GROUP BY
        a.shop_id,
        st.store_code,
        a.dish_code,
        a.dish_short_code
)
SELECT COUNT(1)
FROM wm;


---
    -- 修正销量数据
with actual_sales_data AS (
    -- 真实销量数据
    SELECT  a.store_code,
            a.dish_unicode,
            a.ds,
            a.dish_code,
            SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT  store_code,
                dish_unicode,
                mdm_dish_id,
                ds,
                dish_name,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT  dish_connect_stan_id,
                CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
                CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
                CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
                ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds
)

SELECT  store_code
        ,dish_unicode
        ,ds
        ,cast(MAX(sale_quantity) as INT) AS sale_quantity
FROM    alg_prd.ods_forecast_dish_sale_statistics_fix_di
WHERE   ds = ${bizdate}
GROUP BY store_code
         ,dish_unicode
         ,ds
UNION
SELECT  store_code
        ,dish_unicode
        ,ds
        ,MAX(sale_quantity) AS sale_quantity
FROM    actual_sales_data
WHERE   ds = ${bizdate}
GROUP BY store_code
         ,dish_unicode
         ,ds;

----
WITH actual_sales_data AS (
    -- 真实销量数据
    SELECT  a.store_code,
            a.dish_unicode,
            a.ds,
            a.dish_code,
            SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity
    FROM (
        SELECT  store_code,
                dish_unicode,
                mdm_dish_id,
                ds,
                dish_name,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT  dish_connect_stan_id,
                CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
                CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
                CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
                ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds
)

SELECT 
    f.store_code,
    f.dish_unicode,
    f.ds,
    CAST(f.sale_quantity AS INT) AS fix_sale_quantity,
    COALESCE(a.sale_quantity, 0) AS actual_sale_quantity,
    COALESCE(a.sale_quantity, 0) - CAST(f.sale_quantity AS INT) AS diff_actual_minus_fix,
    ROUND((COALESCE(a.sale_quantity, 0) - CAST(f.sale_quantity AS INT)) * 100.0 / NULLIF(CAST(f.sale_quantity AS INT), 0), 2) AS diff_pct
FROM (
    SELECT store_code, dish_unicode, ds, MAX(sale_quantity) AS sale_quantity
    FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di
    WHERE ds = ${bizdate}
    GROUP BY store_code, dish_unicode, ds
) f
LEFT JOIN (
    SELECT store_code, dish_unicode, ds, MAX(sale_quantity) AS sale_quantity
    FROM actual_sales_data
    WHERE ds = ${bizdate}
    GROUP BY store_code, dish_unicode, ds
) a
    ON f.store_code = a.store_code 
   AND f.dish_unicode = a.dish_unicode 
   AND f.ds = a.ds
ORDER BY f.store_code, f.dish_unicode,ROUND((COALESCE(a.sale_quantity, 0) - CAST(f.sale_quantity AS INT)) * 100.0 / NULLIF(CAST(f.sale_quantity AS INT), 0), 2)
, f.ds;



--
SELECT
  anchor_ds,
  type,
  target_ds,
  sum(model_pred)
 FROM argo_2.src_oss_muti_model_forecast_end
 WHERE ds = '20260517'
 GROUP BY anchor_ds,target_ds,type;



 ---
 SELECT bizdate,SUM(sale_quantity)
from argo_2.dwd_forecast_dish_feature_newa_di
where ds='20260517' GROUP BY bizdate;

---

WITH profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        dish_type_parent_name,
        standard_name,
        actual_cost_price AS profit
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds >= ${month1}
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
    --   AND dish_type_parent_name <> '外卖'
    --   AND actual_sale_price_ti / actual_cost_price < 10
),

profit_std AS (
    -- 门店 + 菜品 + 规格 的整份成本
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name,
        standard_name
),

profit_dish AS (
    -- 门店 + 菜品 的整份成本兜底
    SELECT
        store_name,
        dish_code,
        dish_name,
        AVG(profit) AS profit
    FROM profit_base
    WHERE profit < 240
      AND profit > 0
    GROUP BY
        store_name,
        dish_code,
        dish_name
),

sale AS (
    SELECT
        shop_name,
        dish_code,
        dish_name,
        standard_name,
        pay_quantity,
        pay_money,
        REPLACE(SUBSTR(busi_date, 1, 10), '-', '') AS busi_date
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >= '${today-30}'
      AND dish_name NOT LIKE '%自选料台%'
      AND pay_money > 0
      AND dish_parent_class <> '套餐'
)
,base as (
SELECT
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date,
    SUM(s.pay_quantity) AS pay_quantity,
    SUM(s.pay_money) AS pay_money,

    -- 命中规格取整份成本；规格未命中则按门店菜品取半份成本
    AVG(
        CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE NULL
        END
    ) AS unit_cost,

    SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS total_cost,

    SUM(s.pay_money) - SUM(
        s.pay_quantity * CASE
            WHEN ps.profit IS NOT NULL THEN ps.profit
            WHEN ps.profit IS NULL AND pd.profit IS NOT NULL THEN pd.profit / 2
            ELSE 0
        END
    ) AS pay_money_30d

FROM sale s
LEFT JOIN profit_std ps
    ON s.shop_name = ps.store_name
   AND s.dish_code = ps.dish_code
   AND s.standard_name = ps.standard_name
LEFT JOIN profit_dish pd
    ON s.shop_name = pd.store_name
   AND s.dish_code = pd.dish_code
GROUP BY
    s.shop_name,
    s.dish_code,
    s.dish_name,
    s.standard_name,
    s.busi_date
)
,base1 as (
      SELECT
    --shop_name,
    dish_code,
    SUM(pay_money_30d) AS pay_money_30d
  FROM base
  where pay_money_30d>0
  GROUP BY
    --shop_name,
    dish_code
)
,
ordered AS (
  SELECT
    dish_code,
    pay_money_30d,
    SUM(pay_money_30d) OVER () AS total_pay_money,
    SUM(pay_money_30d) OVER (
      ORDER BY pay_money_30d DESC, dish_code
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_pay_money
  FROM base1
  WHERE pay_money_30d > 0
)
,
tangshi_single_linshi_0413_abc as (
SELECT
  --shop_name,
  dish_code,
  pay_money_30d,
  total_pay_money,
  cum_pay_money,
  cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) AS cum_pct,
  CASE
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.25 THEN 'A'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.5 THEN 'B'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.75 THEN 'C'
    WHEN cum_pay_money * 1.0 / NULLIF(total_pay_money, 0) <= 0.8 THEN 'D'
    ELSE 'E'
  END AS abc_band
FROM ordered),
 actual_sales_data AS (
    -- 真实销量数据
    SELECT  a.store_code,
            a.dish_unicode,
            a.ds,
            a.dish_code,
            SUM(NVL(b.pay_quantity, 0) + NVL(b.free_quantity, 0) + NVL(b.gift_quantity, 0)) AS sale_quantity,
                            dish_type_children_code,
                dish_type_children_name
    FROM (
        SELECT  store_code,
                dish_unicode,
                mdm_dish_id,
                ds,
                dish_name,
                dish_code,
                dish_type_children_code,
                dish_type_children_name
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
    ) a
    LEFT JOIN (
        SELECT  dish_connect_stan_id,
                CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
                CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
                CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity,
                ds
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${bizdate}'
          AND ds >= REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), CAST('${duration}' AS INT), 'dd'), 1, 10), '-', '')
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code, a.dish_unicode, a.dish_code, a.ds,                dish_type_children_code,
                dish_type_children_name
)
SELECT dish_type_children_code,
                dish_type_children_name ,sum(sale_quantity),
                COUNT(distinct dish_unicode),sum(sale_quantity)/(COUNT(distinct dish_unicode)*count(distinct ds)),
                avg(sale_quantity),
                AVG(CASE WHEN sale_quantity > 0 THEN sale_quantity END) AS avg_positive_sale
                 from actual_sales_data
where dish_code NOT in (select dish_code from tangshi_single_linshi_0413_abc where abc_band in ('A','B','C','D')) 
                GROUP BY dish_type_children_code,
                dish_type_children_name
;


----
SELECT  store_code,
            dish_unicode,
            mdm_dish_id,
            ds,
            dish_name,
            dish_code,
            dish_type_children_code,
            dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1', '2')
        AND is_delete = 'N'
        AND is_sale = 'Y'
        AND ds = '${bizdate}' and dish_type_children_name='线上活动';