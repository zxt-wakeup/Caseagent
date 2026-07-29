--@exclude_output=argo_2.dwd_algo_material_recommend_check_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--odps sql 
--********************************************************************--
--create time:2025-11-03 18:44:28
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base AS (
    SELECT
        city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
        material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,reduce_last1,sell_num,
        trans_inventory_all,sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,real_calc_sell,forecast,recommendnum_1,recommendunit,
        max_qty,shop_id,source_code,real_inventory,receive,trans_inventory_all_real,trans_inventory_today,trans_inventory_tomorrow,material_replace_code,is_short_sku,
        expiration_date,max_inventory_date,date_of_stocking,
        non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,store_delivery_type,order_type,hood_sign
        ,deliver_date,short_insurance_inventory,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
        ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
        ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
        ,data_status,replace_material_status,area,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date
        ,limit_quantity_day
        ,one_low_goods_arrived    --单物料低峰到货
        ,one_tall_goods_arrived   --单物料高峰到货
        ,today_plan_shipment      --今日预计开货
        ,recent_delivery_date    --最近一次开货的交货日期
        ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,recent_delivery_date1   --最近一次开货的交货日期
        ,open_store_type          --物料加入智能开货方式
        ,days_since_inventory    --最近盘点距开货日天数
        ,days_since_opengoods   --物料加入智能开货天数
        ,recent_open_days         --最近开货日距开货日天数
        ,count_is_normal            --物料最近盘点是否异常
        ,dish_dd               --新品已售天数
        ,dish_new_online_dd    --新品上线天数
        ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,future_onthewaynum   --未来在途
        ,t_one_refer_order    --单物料T日参考订货
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order     --物料集T日参考订货
        ,t1_set_refer_order
        ,t2_set_refer_order
        ,t3_set_refer_order
        ,t4_set_refer_order
        ,t5_set_refer_order
        ,t6_set_refer_order
        ,t7_set_refer_order
        ,theory_stock
        ,onthewaynum
        ,day_diff
        ,base_recommend1
        ,base_recommend_count
        ,strategy_his_sales
        ,wastage
        ,yc_brand_code
        ,yc_brand_name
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
    FROM argo_2.dwd_algo_material_recommend_check_df
    WHERE ds = '${todayhh}'
)
,unit AS (
    SELECT 
        material_unit_code,material_unit_name,material_code,unit_denominator ,
        unit_molecule,material_base_unit_code,material_base_unit_name as unit_name 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
)


insert overwrite table argo_2.dwd_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
    open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,
    change_amount
    ,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
    a.material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,
    a.reduce_last1
    ,sell_num,trans_inventory_all
    ,sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,
    IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.real_calc_sell),ROUND(SUM(NVL((b.real_calc_sell * unit_denominator / unit_molecule),0)),2)) AS real_calc_sell
    ,forecast,recommendnum_1,recommendunit,a.max_qty
    ,shop_id,source_code,
    real_inventory
    ,IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.receive),ROUND(SUM(NVL((b.receive * unit_denominator / unit_molecule),0)),2)) AS receive,
    trans_inventory_all_real
    ,trans_inventory_today,trans_inventory_tomorrow
    ,material_replace_code,is_short_sku,
    expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt
    ,inventory_level,store_delivery_type,order_type,hood_sign,deliver_date
    ,IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.short_insurance_inventory),ROUND(SUM(NVL((b.short_insurance_inventory * unit_denominator / unit_molecule),0)),2)) AS short_insurance_inventory
    ,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
    ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
    ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
    ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
    ,data_status,replace_material_status,area,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
    ,forecast_yesterday
    ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,a.final_date
    ,limit_quantity_day
    ,one_low_goods_arrived    --单物料低峰到货
    ,one_tall_goods_arrived   --单物料高峰到货
    ,today_plan_shipment      --今日预计开货
    ,recent_delivery_date    --最近一次开货的交货日期
    ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
    ,recent_delivery_date1   --最近一次开货的交货日期
    ,open_store_type          --物料加入智能开货方式
    ,days_since_inventory    --最近盘点距开货日天数
    ,days_since_opengoods   --物料加入智能开货天数
    ,recent_open_days         --最近开货日距开货日天数
    ,count_is_normal            --物料最近盘点是否异常
    ,dish_dd               --新品已售天数
    ,dish_new_online_dd    --新品上线天数
    ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
    ,future_onthewaynum   --未来在途
    ,t_one_refer_order    --单物料T日参考订货
    ,t1_one_refer_order
    ,t2_one_refer_order
    ,t3_one_refer_order
    ,t4_one_refer_order
    ,t5_one_refer_order
    ,t6_one_refer_order
    ,t7_one_refer_order
    ,t_set_refer_order     --物料集T日参考订货
    ,t1_set_refer_order
    ,t2_set_refer_order
    ,t3_set_refer_order
    ,t4_set_refer_order
    ,t5_set_refer_order
    ,t6_set_refer_order
    ,t7_set_refer_order
    ,theory_stock,
    a.onthewaynum,
    a.day_diff
    ,base_recommend1
    ,base_recommend_count
    ,strategy_his_sales
    ,wastage
    ,yc_brand_code
    ,yc_brand_name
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
FROM base a 
LEFT JOIN (
    SELECT shop_id AS shop_id_b,
        material_replace_code AS material_replace_code_b
        ,material_code AS material_code_b
        ,real_calc_sell,receive
        ,short_insurance_inventory
    FROM base
    WHERE NVL(material_replace_code,'X') <> 'X'
) b  
ON a.material_replace_code = b.material_replace_code_b
    AND a.shop_id = b.shop_id_b
LEFT JOIN unit c 
ON b.material_code_b = c.material_code 
    AND a.material_base_unit_name = c.material_unit_name 
    AND a.material_base_unit_code = c.material_unit_code
GROUP BY 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
    open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
    a.material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,sell_num,
    sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,forecast,recommendnum_1,recommendunit,
    shop_id,source_code,material_replace_code,is_short_sku,
    expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,store_delivery_type,
    order_type,hood_sign,deliver_date,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
    ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
    ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
    ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
    ,data_status,replace_material_status,a.max_qty,a.reduce_last1,area,trans_inventory_today,trans_inventory_tomorrow
    ,trans_inventory_all,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
    ,forecast_yesterday
    ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date,limit_quantity_day
    ,one_low_goods_arrived    --单物料低峰到货
    ,one_tall_goods_arrived   --单物料高峰到货
    ,today_plan_shipment      --今日预计开货
    ,recent_delivery_date    --最近一次开货的交货日期
    ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
    ,recent_delivery_date1   --最近一次开货的交货日期
    ,open_store_type          --物料加入智能开货方式
    ,days_since_inventory    --最近盘点距开货日天数
    ,days_since_opengoods   --物料加入智能开货天数
    ,recent_open_days         --最近开货日距开货日天数
    ,count_is_normal            --物料最近盘点是否异常
    ,dish_dd               --新品已售天数
    ,dish_new_online_dd    --新品上线天数
    ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
    ,future_onthewaynum   --未来在途
    ,t_one_refer_order    --单物料T日参考订货
    ,t1_one_refer_order
    ,t2_one_refer_order
    ,t3_one_refer_order
    ,t4_one_refer_order
    ,t5_one_refer_order
    ,t6_one_refer_order
    ,t7_one_refer_order
    ,t_set_refer_order     --物料集T日参考订货
    ,t1_set_refer_order
    ,t2_set_refer_order
    ,t3_set_refer_order
    ,t4_set_refer_order
    ,t5_set_refer_order
    ,t6_set_refer_order
    ,t7_set_refer_order
    ,theory_stock
    ,a.onthewaynum
    ,a.day_diff
    ,base_recommend1
    ,base_recommend_count
    ,a.trans_inventory_all_real
    ,a.real_inventory
    ,a.strategy_his_sales
    ,a.wastage
    ,a.yc_brand_code
    ,a.yc_brand_name
    ,a.wastage_type
    ,a.last14_arrived
    ,a.predict_order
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
;