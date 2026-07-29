--odps sql 
--********************************************************************--
--创建时间:2023-09-14 10:04:16
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH base AS 
    (SELECT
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
    FROM 
        alg_prd_dev.ads_algo_material_recommend_check_df
    WHERE 
        ds = '${todayhh}'
    )
,unit AS 
    (SELECT 
        material_unit_code,c.unit_name AS material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,b.unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) c 
    ON  a.material_unit_code = c.unit_code
    WHERE 
        ds = '${bizdate}'
    )

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.change_amount),ROUND(SUM(NVL((b.change_amount * unit_denominator / unit_molecule),0)),2)) AS change_amount
        ,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
        a.material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,
        a.reduce_last1
        ,sell_num,trans_inventory_all
        ,sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.real_calc_sell),ROUND(SUM(NVL((b.real_calc_sell * unit_denominator / unit_molecule),0)),2)) AS real_calc_sell
        ,forecast,recommendnum_1,recommendunit,a.max_qty
        ,shop_id,source_code,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.real_inventory),ROUND(SUM(NVL((b.real_inventory * unit_denominator / unit_molecule),0)),2)) AS real_inventory
        ,IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.receive),ROUND(SUM(NVL((b.receive * unit_denominator / unit_molecule),0)),2)) AS receive,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.trans_inventory_all_real),ROUND(SUM(NVL((b.trans_inventory_all_real * unit_denominator / unit_molecule),0)),2)) AS trans_inventory_all_real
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
FROM 
    base a 
LEFT JOIN 
    (SELECT shop_id AS shop_id_b,material_replace_code AS material_replace_code_b
    ,material_code AS material_code_b,change_amount
    ,real_calc_sell,IF(real_inventory < 0 ,0,real_inventory) AS real_inventory,receive,trans_inventory_all_real
    ,short_insurance_inventory
    FROM base
    WHERE NVL(material_replace_code,'X') <> 'X'
    ) b  
ON  a.material_replace_code = b.material_replace_code_b
AND a.shop_id = b.shop_id_b
LEFT JOIN 
    unit c 
ON  b.material_code_b = c.material_code AND a.material_base_unit_name = c.material_unit_name
GROUP BY 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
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
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date




