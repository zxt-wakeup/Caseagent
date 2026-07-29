--odps sql 
--********************************************************************--
--创建时间:2026-07-13 16:22:37
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select * from argo_2.dwd_algo_material_recommend_check_df 
where ds='2026062911' and material_code='4045193'
and store_name='深圳新十三店';



---- 
SELECT
 dish_status
 FROM argo_2.dwd_strategy_inputdata_merge_hf
 WHERE ds = '2026062911' and material_code='4045193'
and pos_store_id = '6E23D9AA2DF07844000163E060B04000';


---
set odps.sql.select.output.showcolumntype=true;
SET forecast_gap = 2;

WITH actual_sales_data AS (
    SELECT
        a.store_code,
        a.dish_unicode,
        a.ds,
        a.dish_code,
        SUM(
            NVL(b.pay_quantity, 0)
          + NVL(b.free_quantity, 0)
          + NVL(b.gift_quantity, 0)
        ) AS sale_quantity
    FROM (
        SELECT
            store_code,
            dish_unicode,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1', '2')
          AND is_delete = 'N'
          AND is_sale = 'Y'
          AND ds >= '20260601'
          and pos_store_id ='6E23D9AA2DF07844000163E060B04000'
          and dish_unicode IN (
    1006761,
    40057,
    40058,
    1012248,
    1022701,
    1022893,
    1005907
)
    ) a
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,
            ds,
            CAST(SUM(pay_quantity) AS BIGINT) AS pay_quantity,
            CAST(SUM(free_quantity) AS BIGINT) AS free_quantity,
            CAST(SUM(gift_quantity) AS BIGINT) AS gift_quantity
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '20260601'
        GROUP BY dish_connect_stan_id, ds
    ) b
        ON a.ds = b.ds
       AND a.mdm_dish_id = b.dish_connect_stan_id
    
    GROUP BY
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.ds
),

source2_table AS (
    SELECT
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source AS source2,
        MAX(forecast_qty) AS forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds >= '20260601'
      AND forecast_date = REPLACE(
            CAST(
                DATE_SUB(
                    TO_DATE(ds, 'YYYYMMDD'),
                    -CAST(${forecast_gap} AS INT)
                ) AS STRING
            ),
            '-',
            ''
          )
    GROUP BY
        store_code,
        dish_unicode,
        forecast_date,
        source
),

base AS (
    SELECT
        a.ds AS target_ds,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.sale_quantity,
        s.source2,
        s.forecast_qty
    FROM actual_sales_data a
    LEFT JOIN source2_table s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.ds = s.target_ds
    WHERE a.sale_quantity >= 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
      AND s.forecast_qty IS NOT NULL  
    --   and s.source2!='dish_new_v2'  -- 新品与非新品
),

metrics AS (
    SELECT
    target_ds,
        SUM(ABS(sale_quantity - NVL(forecast_qty, 0))) / SUM(sale_quantity) AS forecast_comprehensive_deviation,

        SUM(
            IF(
                sale_quantity > 0
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) > 5
                AND ABS(sale_quantity - NVL(forecast_qty, 0)) / sale_quantity > 0.2,
                1,
                0
            )
        ) / COUNT(1) AS forecast_badcase_rate,

        SUM(
            IF(
                NVL(forecast_qty, 0) > sale_quantity,
                NVL(forecast_qty, 0) - sale_quantity,
                0
            )
        ) / SUM(sale_quantity) AS forecast_positive_deviation,

        SUM(
            IF(
                NVL(forecast_qty, 0) < sale_quantity,
                sale_quantity - NVL(forecast_qty, 0),
                0
            )
        ) / SUM(sale_quantity) AS forecast_negative_deviation,

        COUNT(1) AS cnt,
        SUM(sale_quantity) AS total_sale_quantity,
        SUM(forecast_qty) AS sum_for_qty

    FROM base
    WHERE target_ds >= '20260620' 
    GROUP BY target_ds
)

SELECT
target_ds,
    ROUND(forecast_comprehensive_deviation, 4) AS forecast_comprehensive_deviation,
    ROUND(forecast_badcase_rate, 4) AS forecast_badcase_rate,
    ROUND(forecast_positive_deviation, 4) AS forecast_positive_deviation,
    ROUND(forecast_negative_deviation, 4) AS forecast_negative_deviation,
    cnt,
    total_sale_quantity,
    sum_for_qty
FROM metrics
ORDER BY target_ds DESC;

---
       SELECT
            store_code,
            store_name,
            dish_unicode,
            dish_name,
            mdm_dish_id,
            dish_code,
            ds
        FROM cmdm.dim_itm_dish
        WHERE 
        -- dish_type IN ('1', '2')
        --   AND is_delete = 'N'
        --   AND is_sale = 'Y'
          ds = '20260628'
          and pos_store_id ='6E23D9AA2DF07844000163E060B04000'
          and dish_unicode IN (
    1006761,
    40057,
    40058,
    1012248,
    1022701,
    1022893,
    1005907
);


---
 SELECT 
        pos_store_id,
        material_code,
        fc_list  
    FROM argo_2.ads_forecast_data_fusion_std_fix_df 
    WHERE ds = 2026062911 and pos_store_id ='6E23D9AA2DF07844000163E060B04000';

----
SELECT
  store_code,
  material_code,
  material_name,
  stock_unit,
  biz_date,
  forecast_qty,
  forecast_version,
  source,
  calc_date,
  etl_time,
  flag,
  pos_store_id,
  ds
 FROM argo_2.ads_forecast_dish_sale_data_df
 WHERE ds = '20260628' and  pos_store_id ='6E23D9AA2DF07844000163E060B04000';



 ---
 SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2.dwd_dish_status_df
 WHERE ds = '20260629' 
 and   pos_store_id ='6E23D9AA2DF07844000163E060B04000' and 
 material_code ='4045193';