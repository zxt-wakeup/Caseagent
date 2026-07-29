--odps sql 
--********************************************************************--
--创建时间:2025-03-18 15:49:31
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_inventory_count_isnormal_df(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 customer_code STRING,
-- 	 store_code STRING,
-- 	 change_time DATETIME COMMENT '库存流水收货入库时间',
-- 	 standard_quantity STRING COMMENT '标准规格',
-- 	 change_amount STRING COMMENT '盘差',
-- 	 material_unit STRING COMMENT '单位',
-- 	 check_time DATETIME COMMENT '最近盘点核查时间',
--      complete_time DATETIME COMMENT '最近盘点完成时间',
--      sorting_inventory STRING COMMENT '盘点库存',
--      add_goods STRING COMMENT '收货入库',
-- 	 is_normal STRING COMMENT '最近盘点是否正常'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='最近盘点是否正常') 
-- LIFECYCLE 36500;
SELECT  city_name
        ,store_code
        ,store_name
        ,parent_category_name
        ,parent_category_id
        ,category_name
        ,category_id
        ,material_code
        ,material_name
        ,real_qty_last5
        ,open_num_last7
        ,forecast_qty_2
        ,recommendnum
        ,sorting_inventory
        ,change_amount
        ,sorting_inventory_last1
        ,change_amount_last1
        ,open_num_low
        ,open_num_high
        ,material_base_unit_code
        ,material_base_unit_name
        ,safe_inventory
        ,surplus_available_stock
        ,version
        ,business_type
        ,divides
        ,safe_day
        ,add_last1
        ,reduce_last1
        ,sell_num
        ,trans_inventory_all
        ,sell_num_low
        ,sell_num_hight
        ,safe_inventory_avg
        ,forecast_inventory_avg
        ,recommendnum_hc
        ,status
        ,real_calc_sell
        ,forecast
        ,recommendnum_1
        ,recommendunit
        ,max_qty
        ,shop_id
        ,source_code
        ,real_inventory
        ,receive
        ,trans_inventory_all_real
        ,trans_inventory_today
        ,trans_inventory_tomorrow
        ,material_replace_code
        ,is_short_sku
        ,expiration_date
        ,max_inventory_date
        ,date_of_stocking
        ,non_daily_leading_time
        ,recent_order_forbid_date_cnt
        ,inventory_level
        ,store_delivery_type
        ,order_type
        ,hood_sign
        ,deliver_date
        ,short_insurance_inventory
        ,leading_time
        ,sell_num_avg_today
        ,sell_num_avg_tomorrow
        ,sell_num_avg_after_tomorrow
        ,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory
        ,sell_num_avg_sellday
        ,trans_sell_num_avg
        ,spec_proportion
        ,real_order_num
        ,min_target_inventory
        ,max_target_inventory
        ,is_weekend
        ,redeuce_today
        ,is_thaw_time
        ,is_chao_ma
        ,forecast_today
        ,forecast_tomorrow
        ,forecast_after_tomorrow
        ,rule_value
        ,beginning_inventory
        ,data_id
        ,next_order_date
        ,is_order_day
        ,sales_days
        ,is_open_gyl
        ,is_sale
        ,recommendunitcode
        ,turnover_day
        ,data_status
        ,replace_material_status
        ,area
        ,order_inspection
        ,is_distribute
        ,if_manual_buffer
        ,forecast_today_4
        ,forecast_today_5
        ,forecast_today_6
        ,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log
        ,foc_rate
        ,hood_order_type
        ,order_real_json
        ,min_quantity
        ,final_date
        ,limit_quantity_day
        ,one_low_goods_arrived
        ,one_tall_goods_arrived
        ,today_plan_shipment
        ,recent_delivery_date
        ,recent_ship_num
        ,recent_delivery_date1
        ,open_store_type
        ,days_since_inventory
        ,days_since_opengoods
        ,recent_open_days
        ,count_is_normal
        ,dish_dd
        ,dish_new_online_dd
        ,is_new_type
        ,future_onthewaynum
        ,t_one_refer_order
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order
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
FROM    argo_2.dwd_algo_material_recommend_check_df
WHERE   ds = 2025112111
AND     material_code = '4005824'
AND     shop_id = '65AF1D41FE5EA2DB000163E32A492053'
UNION 
SELECT  city_name
        ,store_code
        ,store_name
        ,parent_category_name
        ,parent_category_id
        ,category_name
        ,category_id
        ,material_code
        ,material_name
        ,real_qty_last5
        ,open_num_last7
        ,forecast_qty_2
        ,recommendnum
        ,sorting_inventory
        ,change_amount
        ,sorting_inventory_last1
        ,change_amount_last1
        ,open_num_low
        ,open_num_high
        ,material_base_unit_code
        ,material_base_unit_name
        ,safe_inventory
        ,surplus_available_stock
        ,version
        ,business_type
        ,divides
        ,safe_day
        ,add_last1
        ,reduce_last1
        ,sell_num
        ,trans_inventory_all
        ,sell_num_low
        ,sell_num_hight
        ,safe_inventory_avg
        ,forecast_inventory_avg
        ,recommendnum_hc
        ,status
        ,real_calc_sell
        ,forecast
        ,recommendnum_1
        ,recommendunit
        ,max_qty
        ,shop_id
        ,source_code
        ,real_inventory
        ,receive
        ,trans_inventory_all_real
        ,trans_inventory_today
        ,trans_inventory_tomorrow
        ,material_replace_code
        ,is_short_sku
        ,expiration_date
        ,max_inventory_date
        ,date_of_stocking
        ,non_daily_leading_time
        ,recent_order_forbid_date_cnt
        ,inventory_level
        ,store_delivery_type
        ,order_type
        ,hood_sign
        ,deliver_date
        ,short_insurance_inventory
        ,leading_time
        ,sell_num_avg_today
        ,sell_num_avg_tomorrow
        ,sell_num_avg_after_tomorrow
        ,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory
        ,sell_num_avg_sellday
        ,trans_sell_num_avg
        ,spec_proportion
        ,real_order_num
        ,min_target_inventory
        ,max_target_inventory
        ,is_weekend
        ,redeuce_today
        ,is_thaw_time
        ,is_chao_ma
        ,forecast_today
        ,forecast_tomorrow
        ,forecast_after_tomorrow
        ,rule_value
        ,beginning_inventory
        ,data_id
        ,next_order_date
        ,is_order_day
        ,sales_days
        ,is_open_gyl
        ,is_sale
        ,recommendunitcode
        ,turnover_day
        ,data_status
        ,replace_material_status
        ,area
        ,order_inspection
        ,is_distribute
        ,if_manual_buffer
        ,forecast_today_4
        ,forecast_today_5
        ,forecast_today_6
        ,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log
        ,foc_rate
        ,hood_order_type
        ,order_real_json
        ,min_quantity
        ,final_date
        ,limit_quantity_day
        ,one_low_goods_arrived
        ,one_tall_goods_arrived
        ,today_plan_shipment
        ,recent_delivery_date
        ,recent_ship_num
        ,recent_delivery_date1
        ,open_store_type
        ,days_since_inventory
        ,days_since_opengoods
        ,recent_open_days
        ,count_is_normal
        ,dish_dd
        ,dish_new_online_dd
        ,is_new_type
        ,future_onthewaynum
        ,t_one_refer_order
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order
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
        ,'1' as yc_brand_code
        FROM alg_prd.ads_algo_material_recommend_check_df where ds = 2025112111
    and store_name in ('西安四十五店','南京二十五店','艺迪武汉品牌一店','武汉八店','郑州四十五店','青岛五店')
    and material_code = '4005824'
    and shop_id = '65AF1D41FE5EA2DB000163E32A492053'
;
        














        SELECT * FROM argo_2.dwd_strategy_inputdata_merge_hf where ds= 2025112111
        and pos_store_id='65AF1D41FE5EA2DB000163E32A492053';


select * from argo_2.ads_forecast_data_fusion_std_fix_df 
where ds = '2025112111'
and pos_store_id='65AF1D41FE5EA2DB000163E32A492053';


select * from argo_2.ads_forecast_dish_sale_data_df
where ds = '20251120'
and pos_store_id='65AF1D41FE5EA2DB000163E32A492053';


select * from alg_prd.ads_forecast_dish_sale_data_di
where ds = '20251120'
and store_code = '130919';