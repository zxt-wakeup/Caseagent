--@exclude_output=alg_prd.ads_algo_material_recommend_check_df
--@exclude_output=argo_2.dwd_algo_material_recommend_check_df
--@exclude_input=argo_2.src_scm_check_tools_config_df
--@exclude_input=argo_2.src_scm_config_field_value_group_df
--odps sql 
--********************************************************************--
--create time:2025-11-03 17:45:16
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH tb AS (
    SELECT city_name,
            store_code,
            store_name,
            parent_category_name,
            parent_category_id,
            category_name,
            category_id,
            a.material_code,
            material_name,
            real_qty_last5,
            open_num_last7,
            forecast_qty_2,
            nvl(c.final_order_kg, nvl(b.final_order_kg, a.recommendnum)) as recommendnum,
            sorting_inventory,
            change_amount,
            sorting_inventory_last1,
            change_amount_last1,
            open_num_low,
            open_num_high,
            material_base_unit_code,
            material_base_unit_name,
            safe_inventory,
            surplus_available_stock,
            version,
            business_type,
            divides,
            safe_day,
            add_last1,
            reduce_last1,
            sell_num,
            trans_inventory_all,
            sell_num_low,
            sell_num_hight,
            safe_inventory_avg,
            forecast_inventory_avg,
            recommendnum_hc,
            status,
            real_calc_sell,
            forecast,
            nvl(c.final_order_kg, nvl(b.final_order_kg, a.recommendnum_1)) as recommendnum_1,
            recommendunit,
            max_qty,
            shop_id,
            source_code,
            real_inventory,
            receive,
            trans_inventory_all_real,
            trans_inventory_today,
            trans_inventory_tomorrow,
            material_replace_code,
            is_short_sku,
            expiration_date,
            max_inventory_date,
            date_of_stocking,
            non_daily_leading_time,
            recent_order_forbid_date_cnt,
            inventory_level,
            store_delivery_type,
            order_type,
            hood_sign,
            deliver_date,
            short_insurance_inventory,
            leading_time,
            sell_num_avg_today,
            sell_num_avg_tomorrow,
            sell_num_avg_after_tomorrow,
            sell_num_avg_yesterday,
            sell_num_avg_begin_inventory,
            sell_num_avg_sellday,
            trans_sell_num_avg,
            spec_proportion,
            real_order_num,
            min_target_inventory,
            max_target_inventory,
            is_weekend,
            redeuce_today,
            is_thaw_time,
            is_chao_ma,
            forecast_today,
            forecast_tomorrow,
            forecast_after_tomorrow,
            rule_value,
            beginning_inventory,
            data_id,
            next_order_date,
            is_order_day,
            sales_days,
            is_open_gyl,
            is_sale,
            recommendunitcode,
            turnover_day,
            data_status,
            replace_material_status,
            area,
            order_inspection,
            is_distribute,
            if_manual_buffer,
            forecast_today_4,
            forecast_today_5,
            forecast_today_6,
            forecast_today_7,
            forecast_yesterday,
            calc_date_sale_log,
            foc_rate,
            hood_order_type,
            order_real_json,
            min_quantity,
            final_date,
            limit_quantity_day,
            one_low_goods_arrived,
            one_tall_goods_arrived,
            today_plan_shipment,
            recent_delivery_date,
            recent_ship_num,
            recent_delivery_date1,
            open_store_type,
            days_since_inventory,
            days_since_opengoods,
            recent_open_days,
            count_is_normal,
            dish_dd,
            dish_new_online_dd,
            is_new_type,
            future_onthewaynum,
            t_one_refer_order,
            t1_one_refer_order,
            t2_one_refer_order,
            t3_one_refer_order,
            t4_one_refer_order,
            t5_one_refer_order,
            t6_one_refer_order,
            t7_one_refer_order,
            t_set_refer_order,
            t1_set_refer_order,
            t2_set_refer_order,
            t3_set_refer_order,
            t4_set_refer_order,
            t5_set_refer_order,
            t6_set_refer_order,
            t7_set_refer_order,
            theory_stock,
            onthewaynum,
            day_diff,
            base_recommend1,
            base_recommend_count,
            strategy_his_sales,
            wastage,
            yc_brand_code,
            yc_brand_name
            ,wastage_type
            ,last14_arrived
            ,predict_order
            ,t_minus1_expired_num
            ,t_expired_base_unit_num
            ,t1_expired_base_unit_num
            ,t2_expired_base_unit_num
            ,t3_expired_base_unit_num
            ,t4_expired_base_unit_num
            ,t5_expired_base_unit_num
            ,t6_expired_base_unit_num
            ,t7_expired_base_unit_num
            ,is_over_short_shelf_life
            ,cutoff_flag
            ,ROUND(
                CASE
                    WHEN deliver_offset <= 0
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 0
                    THEN COALESCE(forecast_today, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 1
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 1
                    THEN COALESCE(forecast_tomorrow, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 2
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 2
                    THEN COALESCE(forecast_after_tomorrow, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 3
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 3
                    THEN COALESCE(forecast_today_4, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 4
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 4
                    THEN COALESCE(forecast_today_5, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 5
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 5
                    THEN COALESCE(forecast_today_6, 0)
                    ELSE 0
                END
                +
                CASE
                    WHEN deliver_offset <= 6
                    AND deliver_offset + recent_order_forbid_date_cnt - 1 >= 6
                    THEN COALESCE(forecast_today_7, 0)
                    ELSE 0
                END
            ,4) AS forecast_num
        FROM (SELECT
                *,
                DATEDIFF(
                    TO_DATE(CAST(final_date AS STRING), 'yyyymmdd'),
                    GETDATE(),
                    'dd'
                ) AS deliver_offset
            FROM argo_2.dwd_algo_material_recommend_check_df
            WHERE ds = '${todayhh}'
        ) AS a 
        left join (
            select pos_store_id,material_code, biz_date,final_order_kg from argo_2.ads_mutton_order_plan_di
            where ds = MAX_PT('argo_2.ads_mutton_order_plan_di')
        ) b
        on a.shop_id = b.pos_store_id 
        and a.material_code = b.material_code 
        and a.final_date = b.biz_date 
        left join (
                select
                    pos_store_id,
                    material_code,
                    biz_date,
                    final_order_kg
                from argo_2.ads_auto_beef_order_plan_di
                where ds = max_pt('argo_2.ads_auto_beef_order_plan_di')
            ) c
                on a.shop_id = c.pos_store_id
            and a.material_code = c.material_code
            and a.final_date = c.biz_date
        --FROM alg_prd.ads_algo_material_recommend_check_df
        WHERE CASE WHEN SUBSTR(ds,9,2) < '14' AND is_distribute = '是' AND cutoff_flag = '否' THEN '1'
                WHEN SUBSTR(ds,9,2) >= '14'  AND cutoff_flag = '是' THEN '1'
            ELSE '0' END = '1'
        AND parent_category_name <> '成品菜'
)
,tb2 AS (
    SELECT store_code
        ,material_replace_code
        ,SUM(IF(NVL(is_open_gyl,'否') = '是',1,0)) AS is_open_gyl
    FROM tb
    WHERE tb.material_replace_code IS NOT NULL --有替换物料
      AND NVL(tb.is_order_day,'否') = '否' --今日不开货
    GROUP BY store_code,material_replace_code
)
insert overwrite table argo_2.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT tb.*
FROM tb
JOIN tb2
  ON tb.store_code = tb2.store_code
 AND tb.material_replace_code = tb2.material_replace_code
 AND tb2.is_open_gyl = 0  --蜀海无可开货物料
UNION
SELECT tb.*
FROM tb
JOIN tb2
  ON tb.store_code = tb2.store_code
 AND tb.material_replace_code = tb2.material_replace_code
 AND tb2.is_open_gyl >= 1 --蜀海有可开货物料
WHERE tb.is_open_gyl = '是'
UNION
SELECT tb.*
FROM tb
WHERE tb.material_replace_code IS NULL --无替换物料
  AND NVL(tb.is_order_day,'否') = '否'  --今日不开货数据
UNION
SELECT tb.*
FROM tb
WHERE tb.is_order_day = '是'  --今日开货数据
;


insert overwrite table alg_prd.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  real_qty_last5,
  open_num_last7,
  forecast_qty_2,
  recommendnum,
  sorting_inventory,
  change_amount,
  sorting_inventory_last1,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  safe_inventory_avg,
  forecast_inventory_avg,
  recommendnum_hc,
  status,
  real_calc_sell,
  forecast,
  recommendnum_1,
  recommendunit,
  max_qty,
  shop_id,
  source_code,
  real_inventory,
  receive,
  trans_inventory_all_real,
  trans_inventory_today,
  trans_inventory_tomorrow,
  material_replace_code,
  is_short_sku,
  expiration_date,
  max_inventory_date,
  date_of_stocking,
  non_daily_leading_time,
  recent_order_forbid_date_cnt,
  inventory_level,
  store_delivery_type,
  order_type,
  hood_sign,
  deliver_date,
  short_insurance_inventory,
  leading_time,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  sell_num_avg_begin_inventory,
  sell_num_avg_sellday,
  trans_sell_num_avg,
  spec_proportion,
  real_order_num,
  min_target_inventory,
  max_target_inventory,
  is_weekend,
  redeuce_today,
  is_thaw_time,
  is_chao_ma,
  forecast_today,
  forecast_tomorrow,
  forecast_after_tomorrow,
  rule_value,
  beginning_inventory,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  turnover_day,
  data_status,
  replace_material_status,
  area,
  order_inspection,
  is_distribute,
  if_manual_buffer,
  forecast_today_4,
  forecast_today_5,
  forecast_today_6,
  forecast_today_7,
  forecast_yesterday,
  calc_date_sale_log,
  foc_rate,
  hood_order_type,
  order_real_json,
  min_quantity,
  final_date,
  limit_quantity_day,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  today_plan_shipment,
  recent_delivery_date,
  recent_ship_num,
  recent_delivery_date1,
  open_store_type,
  days_since_inventory,
  days_since_opengoods,
  recent_open_days,
  count_is_normal,
  dish_dd,
  dish_new_online_dd,
  is_new_type,
  future_onthewaynum,
  t_one_refer_order,
  t1_one_refer_order,
  t2_one_refer_order,
  t3_one_refer_order,
  t4_one_refer_order,
  t5_one_refer_order,
  t6_one_refer_order,
  t7_one_refer_order,
  t_set_refer_order,
  t1_set_refer_order,
  t2_set_refer_order,
  t3_set_refer_order,
  t4_set_refer_order,
  t5_set_refer_order,
  t6_set_refer_order,
  t7_set_refer_order,
  theory_stock,
  onthewaynum,
  day_diff,
  base_recommend1,
  base_recommend_count,
  strategy_his_sales,
  wastage
 FROM argo_2.ads_algo_material_recommend_check_df
 WHERE ds = '${todayhh}'
 ; 





