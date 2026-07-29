--odps sql 
--********************************************************************--
--创建时间:2025-03-19 22:54:11
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
--F





set odps.sql.type.system.odps2 = true;
with new_old_store as (
    SELECT  nvl(s.store_new_code,a.stand_store_id) AS store_code
            ,nvl(s.store_new_name,a.store_name) AS store_name
            ,s.store_old_name as store_old_name
            ,a.shop_id as pos_store_id
            ,store_old_code
    FROM    udi.src_supply_td_shop_hf a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
    ON      s.lose_date IS NULL
    AND     a.stand_store_id = s.store_new_code
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                            ,arrival_period
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                    and sap_code is not null
                ) b
    ON      NVL(s.sap_new_code,a.sap_shop_code) = sap_code
    WHERE   pt = MAX_PT('udi.src_supply_td_shop_hf')
    and a.sap_shop_code <> ''
),
-- cutoff as (
--     select COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
--         -- COALESCE(t2.store_name,t3.store_name) as shop_name,
--         category_name,max(cutoff_flag) as cutoff_flag
--     from (
--         SELECT shop_name,category_name,1 AS cutoff_flag 
--         FROM alg_prd.src_algo_material_recommend_cutoff_df
--         WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
--         GROUP BY shop_name,category_name
--     ) t1
--     left join new_old_store t2
--     on t1.shop_name = t2.store_name
--     left join new_old_store t3
--     on t1.shop_name = t3.store_old_name
--     group by COALESCE(t2.pos_store_id,t3.pos_store_id),category_name
-- )
cutoff as (
    select pos_store_id,material_code,1 AS cutoff_flag 
    from alg_prd.dwd_jxc_cutoff_material_deal_df
    where ds = max_pt('alg_prd.dwd_jxc_cutoff_material_deal_df')
)
,dif AS (
    SELECT shop_id,CAST (MAX(day_diff) AS STRING ) AS day_diff 
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = '${bizdate}'
    GROUP BY shop_id
)
,dif_d AS (
    SELECT pos_store_id AS shop_id
          ,CASE WHEN MAX(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          )) IN (2,3) THEN MAX(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          ))
          ELSE 1 END
           AS day_diff
    FROM alg_prd.ads_scm_order_freq_conf_df
    WHERE SUBSTR(hs,1,8) = '${today}'
    AND GET_JSON_OBJECT(order_date, '$[0]') = '${today}'
    AND hs LIKE '%11'
    GROUP BY pos_store_id
)
,clutter AS (
    SELECT shop_id,material_code
    ,MAX(final_inventory) AS final_inventory
    ,MAX(re_low_table2) AS re_low_table2
    ,MAX(re_top_table2) AS re_top_table2
    ,MAX(sales_inventory) AS sales_inventory
    FROM alg_prd.dwd_small_start_inventory_df
    WHERE ds='${today}'
    GROUP BY shop_id,material_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_strategy_inputdata_merge_di PARTITION(ds='${todayhh}')
SELECT    -- 选择需要的字段并进行缺失值填充
    t3.pos_store_id,
    t3.material_code,
    t3.material_name,
    t3.category_id,
    nvl(t3.category_name,'Null'),
    nvl(t3.parent_category_id,'Null'),
    nvl(t3.parent_category_name,'Null'),
    t3.material_base_unit_code,
    t3.material_base_unit_name,
    cast(stock_days as bigint),
    cast(work_time as DOUBLE),
    t3.city_name,
    t3.sap_store_id,
    t3.shop_name,
    cast(store_status_code as double),
    t3.store_code,
    COALESCE(t3.logistic, '{"leading_time":1}') AS logistic,
    COALESCE(t3.bom, '{}') AS bom,
    COALESCE(t3.receive, 0) AS receive,
    COALESCE(t3.sell, 0) AS sell,
    COALESCE(t3.spec, '{}') AS spec,
    COALESCE(t1.order_freq, '{"no_order_date":[]}') AS order_freq,
    COALESCE(t1.dish_status, '{}') AS dish_status,
    COALESCE(NVL(clutter.re_top_table2,t1.avg_hight_dailysales), 0.1) AS avg_hight_dailysales,
    COALESCE(NVL(clutter.re_low_table2,t1.avg_low_dailysales), 0.1) AS avg_low_dailysales,
    COALESCE(NVL(clutter.final_inventory,t1.max_qty), 0.1) AS max_qty,
    COALESCE(t1.open_num_today, 0) AS open_num_today,
    COALESCE(t1.date_type_list, '[]') AS date_type_list,
    COALESCE(t1.max_30_in, '{}') AS max_30_in,
    COALESCE(t1.recommend_abnormal_flag, '0') AS recommend_abnormal_flag,
    COALESCE(t1.recommend_diff, '{}') AS recommend_diff,
    COALESCE(t1.learning_about_humanity, '{}') AS learning_about_humanity,
    cast(COALESCE(t1.inventory_y, 0) as double) AS inventory_y,
    COALESCE(t1.order_real_json, '{}') AS order_real_json,
    COALESCE(t1.order_real_rate, '{}') AS order_real_rate,
    COALESCE(t1.order_date_real_order, '{}') AS order_date_real_order,
    COALESCE(t1.fc_list, '{}') AS fc_list,
    COALESCE(t1.material_sale, '{}') AS material_sale,
    COALESCE(t1.safe_day, 7) AS safe_day,
    COALESCE(t1.recommend_list, '{}') AS recommend_list,
    COALESCE(t1.sale_out_list, '{}') AS sale_out_list,
    COALESCE(t1.inventory, 0) AS inventory,
    COALESCE(t1.material_unit_x, '') AS material_unit_x,
    COALESCE(t1.trans_inventory, '{}') AS trans_inventory,
    COALESCE(t1.out_sale, 0) AS out_sale,
    COALESCE(t1.residue, 0) AS residue,
    COALESCE(t1.proportion, 0) AS proportion,
    t1.stockpile_type AS stockpile_type,
    COALESCE(t1.thaw_time, 0) AS thaw_time,
    t1.is_rate_30 AS is_rate_30,
    t1.order_date_real_order_11add AS order_date_real_order_11add,
    t1.is_inventory_trust AS is_inventory_trust,
    t1.is_short_article AS is_short_article,
    t1.order_count AS order_count,
    t1.order_details AS order_details,
    t1.unit_no AS unit_no,
    t1.busi_date AS busi_date,
    cast(COALESCE(t1.qty_add, 0) as DOUBLE) AS qty_add,
    COALESCE(t1.up_ratio, 0) AS up_ratio,
    cast(COALESCE(t1.moq, 1) as double) AS moq,
    COALESCE(t1.order_result_manual, -1) AS order_result_manual,
    COALESCE(t1.new_material_flag, 'X') AS new_material_flag,
    COALESCE(t1.new_material_json, '{}') AS new_material_json,
    t1.short_black AS short_black,
    t1.supplier AS supplier,
    COALESCE(t1.min_spec, 0) AS min_spec,
    COALESCE(t1.min_unit, 0) AS min_unit,
    COALESCE(t1.real_inventory, 0) AS real_inventory,
    t1.material_unit_y AS material_unit_y,
    COALESCE(cutoff.cutoff_flag, 0) AS cutoff_flag,
    COALESCE(IF(t2.max_target_inventory='',-1,t2.max_target_inventory), -1) AS max_target_inventory,
    COALESCE(IF(t2.min_target_inventory='',-1,t2.min_target_inventory), -1) AS min_target_inventory,
    COALESCE(IF(t2.a_1  ='',0,t2.a_1  ), 0) AS a_1,
    COALESCE(IF(t2.a_2  ='',0,t2.a_2  ), 0) AS a_2,
    COALESCE(IF(t2.a_3  ='',0,t2.a_3  ), 0) AS a_3,
    COALESCE(IF(t2.a_4  ='',0,t2.a_4  ), 0) AS a_4,
    COALESCE(IF(t2.b_1_1='',0,t2.b_1_1), 0) AS b_1_1,
    COALESCE(IF(t2.b_1_2='',0,t2.b_1_2), 0) AS b_1_2,
    COALESCE(IF(t2.b_2_1='',0,t2.b_2_1), 0) AS b_2_1,
    COALESCE(IF(t2.b_2_2='',0,t2.b_2_2), 0) AS b_2_2,
    COALESCE(IF(t2.c_1_1='',0,t2.c_1_1), 1) AS c_1_1,
    COALESCE(IF(t2.c_1_2='',0,t2.c_1_2), 1) AS c_1_2,
    COALESCE(t2.primers_hood_json, '{}') AS primers_hood_json,
    t2.upper_coefficients AS upper_coefficients,
    COALESCE(t2.lower_coefficient_1, -1) AS lower_coefficient_1,
    t2.lower_coefficient_2 AS lower_coefficient_2,
    t2.lower_coefficient_3 AS lower_coefficient_3,
    t2.lower_coefficients AS lower_coefficients,
    t2.upper_coefficient_1 AS upper_coefficient_1,
    t2.upper_coefficient_2 AS upper_coefficient_2,
    t2.upper_coefficient_3 AS upper_coefficient_3,
    COALESCE(t2.round_unit_code, 'X') AS round_unit_code,
    COALESCE(t2.round_safe, 1) AS round_safe,
    COALESCE(t2.round_threshold, 1) AS round_threshold,
    t2.inventory_level AS inventory_level,
    t2.inventory_level_unit AS inventory_level_unit,
    t2.inventory_level_unit_code AS inventory_level_unit_code,
    t2.order_num AS order_num,
    COALESCE(t2.order_type, 'normal') AS order_type,
    t2.order_num_unit AS order_num_unit,
    t2.order_num_unit_code AS order_num_unit_code,
    COALESCE(t2._low_peakordercoefficient, 0.0) AS _low_peakordercoefficient,
    COALESCE(t2._high_peakordercoefficient, 0.0) AS _high_peakordercoefficient,
    COALESCE(t2.safe_min_cot, -1) AS safe_min_cot,
    COALESCE(t2.safe_max_cot, -1) AS safe_max_cot,
    COALESCE(t2.is_deal_busi_day, '') AS is_deal_busi_day,
    COALESCE(t2.day_nums, 1) AS day_nums,
    COALESCE(t2.special_material_dosage_json, '{}') AS special_material_dosage_json,
    COALESCE(t2.shelf_life, 0) AS shelf_life,
    COALESCE(t2.open_quantity, 0.1) AS open_quantity,
    COALESCE(t2.base_unit_code, 'X') AS base_unit_code,
    CAST(t4.recommendnum AS INT) AS recommendnum,
    t4.hecha_group,
    COALESCE(IF(t5.parent_category_name IN ('火锅底料','常温','冷冻'),t5.onthewaynum,'0'), '0') AS onthewaynum,
    IF(NVL(NVL(NVL(t5.day_diff, dif.day_diff),dif_d.day_diff),1)>=21,21,NVL(NVL(NVL(t5.day_diff, dif.day_diff),dif_d.day_diff),1)) AS day_diff,
    nvl(fv.ord_way,0) as ord_way,
    nvl(fv.order_type,0) as fruit_order_type,
    nvl(fv.spec_order_unit,0) as spec_order_unit,
    nvl(fv.target_inventory,0) as target_inventory,
    nvl(fv.base_recommend1,0) as base_recommend1,
    nvl(fv.base_recommend_count,0) as base_recommend_count,
    nvl(fv.his_recommend,0) as his_recommend,
    nvl(fv.his_recommend_count,0) as his_recommend_count,
    nvl(ys.high_hist_sales,0) as high_hist_sales,
    nvl(ys.low_hist_sales,0) as low_hist_sales,
    nvl(ys.max_sales,0) as max_sales,
    COALESCE(clutter.final_inventory, '0') as final_inventory,
    IF(clutter.shop_id IS NOT NULL,'1','0') as if_clutter,
    COALESCE(clutter.sales_inventory, '0') as sales_inventory
FROM 
    alg_prd.dwd_strategy_inputdata_sealstock_normal_remake t3
LEFT JOIN 
    alg_prd.dwd_strategy_inputdata_remake t1
ON 
    t3.pos_store_id = t1.pos_store_id
    AND t3.material_code = t1.material_code
    AND t1.ds = '${todayhh}'
LEFT JOIN 
    alg_prd.dwd_strategy_inputdata_sealstock_gensql_remake t2
ON 
    t3.shop_name = t2.shop_name
    AND t3.material_code = t2.material_code
    AND t2.ds = '${todayhh}'
left join (select shopid,material_code,recommendnum,hecha_group from alg_prd.ads_result_doudi_order_df 
            where ds=MAX_PT('alg_prd.ads_result_doudi_order_df') 
            GROUP BY shopid,material_code,recommendnum,hecha_group
            ) t4
on t3.pos_store_id=t4.shopid
and t3.material_code=t4.material_code
-- left JOIN cutoff on t3.pos_store_id=cutoff.pos_store_id
-- and t3.category_name=cutoff.category_name
left JOIN cutoff on t3.pos_store_id=cutoff.pos_store_id
and t3.material_code=cutoff.material_code
LEFT JOIN alg_prd.dws_chain_algo_next_frequency_forecast_df AS t5
ON t3.pos_store_id = t5.shop_id
   AND t3.material_code = t5.material_code
   AND t5.ds = '${bizdate}'
LEFT JOIN dif
ON t3.pos_store_id = dif.shop_id
--and t4.ds='${todayhh}'
LEFT JOIN dif_d
ON t3.pos_store_id = dif_d.shop_id
AND dif_d.day_diff IN ('2','3')
left join (select * from alg_prd.ads_algo_fruit_vegetable_new_df a
where ds=MAX_PT('alg_prd.ads_algo_fruit_vegetable_new_df') 
AND not EXISTS (select * from alg_prd.dws_chain_algo_next_frequency_forecast_df b
where b.ds = '${bizdate}'
and a.store_code = b.store_code
and a.material_code = b.material_code)
) fv
on t3.store_code = fv.store_code
and t3.material_code = fv.material_code
left join (select * from alg_prd.ads_algo_store_material_yesterday_sales_df
where ds = MAX_PT('alg_prd.ads_algo_store_material_yesterday_sales_df')) ys
on t3.pos_store_id = ys.pos_store_id
and t3.material_code = ys.material_code
left join clutter
on t3.pos_store_id = clutter.shop_id
and t3.material_code = clutter.material_code
WHERE 
    t3.ds = '${todayhh}'
;
----


-- ALTER TABLE alg_prd.dwd_strategy_inputdata_merge_di 
-- ADD COLUMNS (
--     ord_way STRING COMMENT '参考订货or均销法',
--     fruit_order_type STRING COMMENT '冷藏、短保、早截单',
--     spec_order_unit STRING COMMENT '大小单位',
--     target_inventory DOUBLE COMMENT '目标库存',
--     base_recommend1 DOUBLE COMMENT '基本推荐量',
--     base_recommend_count DOUBLE COMMENT '基本推荐量的历史推荐次数',
--     his_recommend DOUBLE COMMENT '历史推荐量',
--     his_recommend_count DOUBLE COMMENT '历史推荐次数'
-- );



-- ALTER TABLE alg_prd_dev.dwd_strategy_inputdata_merge_di
-- ADD COLUMN (high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
--  low_hist_sales  DOUBLE COMMENT '最近一个非节假日低峰销量',
-- max_sales       DOUBLE COMMENT 'MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量)'
-- );
