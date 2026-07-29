--odps sql 
--********************************************************************--
--创建时间:2023-11-02 17:07:58
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;
SET odps.stage.mapper.split.size=1;
SET odps.stage.reducer.num=1000;

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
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
    rule_value_deal AS rule_value,
    beginning_inventory,
    data_id,
    next_order_date,
    is_order_day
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
    ,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
    ,forecast_yesterday
    ,calc_date_sale_log
    ,foc_rate,hood_order_type,order_real_json,min_quantity,final_date
FROM 
    (SELECT 
        aa.*
        ,IF(aa.is_rule = 'True',aa.value,'未命中规则') AS rule_value_deal
        ,ROW_NUMBER() OVER(PARTITION BY data_id ORDER BY IF(aa.is_rule = 'True',1,0) DESC,priority ) AS rn 
    FROM 
        (SELECT 
            a.*
            ,deal_check_rule(b.config_values_json,city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,open_num_last7,
            forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,material_base_unit_code,
            material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,reduce_last1,sell_num,trans_inventory_all,
            sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,real_calc_sell,forecast,recommendnum_1,recommendunit,
            max_qty,shop_id,source_code,real_inventory,receive,trans_inventory_all_real,trans_inventory_today,trans_inventory_tomorrow,material_replace_code
            ,is_short_sku
            ,expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,if(store_delivery_type= '非日配店','非日配',store_delivery_type),order_type,
            hood_sign,deliver_date,short_insurance_inventory,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,
            sell_num_avg_yesterday,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,
            max_target_inventory,is_weekend,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,IF (is_thaw_time='1','是','否')
            ,forecast_today,forecast_tomorrow,forecast_after_tomorrow,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7,forecast_yesterday
            ,NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_4_sale'),0),NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_5_sale'),0)
            ,NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_6_sale'),0),NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_7_sale'),0)
            ,replace_material_status
            ) AS is_rule --判断规则True还是False
            ,CAST(b.priority AS INT) AS priority,b.value
        FROM 
            (SELECT
                *,'X' AS link_flag
            FROM 
                alg_prd_dev.ads_algo_material_recommend_check_df
            WHERE 
                ds = '${todayhh}'
            ) a 
        LEFT JOIN 
            (SELECT 
                'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0
            ) b
        ON  a.link_flag = b.link_flag 
        ) aa
    ) aaa
WHERE aaa.rn = 1

;
