---- 
SELECT 
        b.config_values_json,city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,open_num_last7,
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
            ,data_status,replace_material_status,today_plan_shipment,recent_delivery_date,recent_ship_num,recent_delivery_date1,open_store_type,days_since_inventory,days_since_opengoods   
            ,recent_open_days,count_is_normal,dish_dd,dish_new_online_dd,is_new_type,future_onthewaynum,t_one_refer_order,t1_one_refer_order
            ,t2_one_refer_order,t3_one_refer_order,t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,t7_one_refer_order
            ,t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
            ,a.one_low_goods_arrived,a.one_tall_goods_arrived
        FROM 
            (SELECT
                *,'X' AS link_flag
            FROM 
                alg_prd.ads_algo_material_recommend_check_df
            WHERE 
                ds = '${todayhh}' and material_code='4049333' and store_name='杭州二十一店'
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
        ON  a.link_flag = b.link_flag;

---
select recent_open_days
FROM 
        alg_prd.ads_algo_material_recommend_check_df
WHERE 
    ds = '${todayhh}'  and store_name='杭州二十一店';

--- 
select recent_open_days
FROM 
        alg_prd.ads_algo_material_recommend_check_df
WHERE 
    ds = '${todayhh}'  and recent_open_days is not NULL;

---
select parent_category_name from alg_prd.ads_algo_material_recommend_check_df 
where ds = 2025041811 GROUP BY parent_category_name;

---
SELECT 
                'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0 and GET_JSON_OBJECT(config_values_json,'$.value')  in ('【底料】口味物料清0','【底料】鱼酱500底料不用','【底料】疑似未使用物料','【底料】无订货物料')
;
----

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
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;
SET odps.stage.mapper.split.size=1;
SET odps.stage.reducer.num=1000;

CREATE table if not exists uat.ai_order_temporary_0418  as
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
            ,data_status,replace_material_status,today_plan_shipment,recent_delivery_date,recent_ship_num,recent_delivery_date1,open_store_type,days_since_inventory,days_since_opengoods   
            ,recent_open_days,count_is_normal,dish_dd,dish_new_online_dd,is_new_type,future_onthewaynum,t_one_refer_order,t1_one_refer_order
            ,t2_one_refer_order,t3_one_refer_order,t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,t7_one_refer_order
            ,t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
            ,a.one_low_goods_arrived,a.one_tall_goods_arrived

            ) AS is_rule --判断规则True还是False
            ,CAST(b.priority AS INT) AS priority,b.value
        FROM 
            (SELECT
                *,'X' AS link_flag
            FROM 
                alg_prd.ads_algo_material_recommend_check_df 
            WHERE 
                ds = '${todayhh}' and parent_category_name = '火锅底料'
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
            AND status = 0 and GET_JSON_OBJECT(config_values_json,'$.value')  in ('【底料】口味物料清0','【底料】鱼酱500底料不用','【底料】疑似未使用物料','【底料】无订货物料')
            ) b
        ON  a.link_flag = b.link_flag 
        ) aa
    ) aaa
WHERE aaa.rn = 1;

---
SELECT rule_value,COUNT(1) from uat.ai_order_temporary_0418 GROUP BY rule_value;


--
SELECT
    rule_value,COUNT(1)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025041815' GROUP BY rule_value;

 ---
 
SELECT
    recent_open_days
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025041815' GROUP BY recent_open_days;
 
 
 --
 SELECT
    rule_value,COUNT(1)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025041815' GROUP BY rule_value; 

 ---
 select version,COUNT(1) from alg_prd.ads_material_recommend_num_di  where ds=20250421 GROUP BY version;
 ---
 SELECT  version,COUNT(1)  
 FROM alg_prd.ads_algo_material_recommend_check_df WHERE ds=2025042110 GROUP BY version;