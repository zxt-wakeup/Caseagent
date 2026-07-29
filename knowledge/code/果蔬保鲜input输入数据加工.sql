--odps sql 
--********************************************************************--
--创建时间:2025-06-26 10:49:19
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with cutoff as (
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
GROUP BY shop_name,category_name
)
,dif AS (
    SELECT shop_id,CAST (MAX(day_diff) AS STRING ) AS day_diff 
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = '${bizdate}'
    GROUP BY shop_id
)
INSERT OVERWRITE TABLE alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test PARTITION(ds='${todayhh}')
 SELECT 
    -- 选择需要的字段并进行缺失值填充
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
    COALESCE(t1.avg_hight_dailysales, 0.1) AS avg_hight_dailysales,
    COALESCE(t1.avg_low_dailysales, 0.1) AS avg_low_dailysales,
    COALESCE(t1.max_qty, 0.1) AS max_qty,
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
    COALESCE(t5.onthewaynum, '0') AS onthewaynum,
    NVL(t5.day_diff, dif.day_diff) AS day_diff,
    fv.ord_way,
    fv.order_type as fruit_order_type,
    fv.spec_order_unit,
    fv.target_inventory,
    nvl(fv.base_recommend1,0) as base_recommend1,
    fv.base_recommend_count,
    fv.his_recommend,
    fv.his_recommend_count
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
left JOIN cutoff on t3.shop_name=cutoff.shop_name
and t3.category_name=cutoff.category_name
LEFT JOIN alg_prd.dws_chain_algo_next_frequency_forecast_df AS t5
ON t3.pos_store_id = t5.shop_id
   AND t3.material_code = t5.material_code
   AND t5.ds = '${bizdate}'
LEFT JOIN dif
ON t3.pos_store_id = dif.shop_id
--and t4.ds='${todayhh}'
left join (select * from alg_prd_dev.ads_algo_fruit_vegetable_test_v2 a
where ds=MAX_PT('alg_prd_dev.ads_algo_fruit_vegetable_test_v2') 
AND not EXISTS (select * from alg_prd.dws_chain_algo_next_frequency_forecast_df b
where b.ds = '${bizdate}'
and a.store_code = b.store_code
and a.material_code = b.material_code)
) fv
on t3.store_code = fv.store_code
and t3.material_code = fv.material_code
WHERE 
    t3.ds = '${todayhh}'
;
----





--DROP TABLE IF EXISTS alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test;


--  CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test(
-- 	pos_store_id STRING,
-- 	 material_code STRING,
-- 	 material_name STRING,
-- 	 category_id STRING,
-- 	 category_name STRING,
-- 	 parent_category_id STRING,
-- 	 parent_category_name STRING,
-- 	 material_base_unit_code STRING,
-- 	 material_base_unit_name STRING,
-- 	 stock_days BIGINT,
-- 	 work_time DOUBLE,
-- 	 city_name STRING,
-- 	 sap_store_id STRING,
-- 	 shop_name STRING,
-- 	 store_status_code DOUBLE,
-- 	 store_code STRING,
-- 	 logistic STRING,
-- 	 bom STRING,
-- 	 receive DOUBLE,
-- 	 sell DOUBLE,
-- 	 spec STRING,
-- 	 order_freq STRING,
-- 	 dish_status STRING,
-- 	 avg_hight_dailysales DOUBLE,
-- 	 avg_low_dailysales DOUBLE,
-- 	 max_qty DOUBLE,
-- 	 open_num_today FLOAT,
-- 	 date_type_list STRING,
-- 	 max_30_in STRING,
-- 	 recommend_abnormal_flag STRING,
-- 	 recommend_diff STRING,
-- 	 learning_about_humanity STRING,
-- 	 inventory_y DOUBLE,
-- 	 order_real_json STRING,
-- 	 order_real_rate STRING,
-- 	 order_date_real_order STRING,
-- 	 fc_list STRING,
-- 	 material_sale STRING,
-- 	 safe_day STRING,
-- 	 recommend_list STRING,
-- 	 sale_out_list STRING,
-- 	 inventory FLOAT,
-- 	 material_unit_x STRING,
-- 	 trans_inventory STRING,
-- 	 out_sale FLOAT,
-- 	 residue FLOAT,
-- 	 proportion DOUBLE,
-- 	 stockpile_type STRING,
-- 	 thaw_time STRING,
-- 	 is_rate_30 DOUBLE,
-- 	 order_date_real_order_11add DOUBLE,
-- 	 is_inventory_trust INT,
-- 	 is_short_article INT,
-- 	 order_count STRING,
-- 	 order_details STRING,
-- 	 unit_no STRING,
-- 	 busi_date STRING,
-- 	 qty_add DOUBLE,
-- 	 up_ratio DOUBLE,
-- 	 moq DOUBLE,
-- 	 order_result_manual DOUBLE,
-- 	 new_material_flag STRING,
-- 	 new_material_json STRING,
-- 	 short_black INT,
-- 	 supplier STRING,
-- 	 min_spec STRING,
-- 	 min_unit STRING,
-- 	 real_inventory DOUBLE,
-- 	 material_unit_y STRING,
-- 	 cutoff_flag INT,
-- 	 max_target_inventory STRING,
-- 	 min_target_inventory STRING,
-- 	 a_1 STRING,
-- 	 a_2 STRING,
-- 	 a_3 STRING,
-- 	 a_4 STRING,
-- 	 b_1_1 STRING,
-- 	 b_1_2 STRING,
-- 	 b_2_1 STRING,
-- 	 b_2_2 STRING,
-- 	 c_1_1 STRING,
-- 	 c_1_2 STRING,
-- 	 primers_hood_json STRING,
-- 	 upper_coefficients STRING,
-- 	 lower_coefficient_1 STRING,
-- 	 lower_coefficient_2 STRING,
-- 	 lower_coefficient_3 STRING,
-- 	 lower_coefficients STRING,
-- 	 upper_coefficient_1 STRING,
-- 	 upper_coefficient_2 STRING,
-- 	 upper_coefficient_3 STRING,
-- 	 round_unit_code STRING,
-- 	 round_safe STRING,
-- 	 round_threshold STRING,
-- 	 inventory_level STRING,
-- 	 inventory_level_unit STRING,
-- 	 inventory_level_unit_code STRING,
-- 	 order_num STRING,
-- 	 order_type STRING,
-- 	 order_num_unit STRING,
-- 	 order_num_unit_code STRING,
-- 	 `_low_peakordercoefficient` STRING,
-- 	 `_high_peakordercoefficient` STRING,
-- 	 safe_min_cot STRING,
-- 	 safe_max_cot STRING,
-- 	 is_deal_busi_day STRING,
-- 	 day_nums STRING,
-- 	 special_material_dosage_json STRING,
-- 	 shelf_life STRING,
-- 	 open_quantity STRING,
-- 	 base_unit_code STRING,
-- 	 recommendnum INT,
-- 	 hecha_group STRING,
-- 	 onthewaynum STRING COMMENT '非日配期初库存',
-- 	 day_diff STRING COMMENT '非日配备货天数',
--     ord_way STRING,
--     fruit_order_type STRING,
--     spec_order_unit STRING,
--     fruit_target_inventory DOUBLE,
--     base_recommend1 DOUBLE,
--     base_recommend_count DOUBLE,
--     his_recommend DOUBLE,
--     his_recommend_count DOUBLE
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='策略读数模块合并数据-果蔬保鲜测试') 
-- LIFECYCLE 300;



-- select * from alg_prd.dwd_strategy_inputdata_merge_di
-- where ds = MAX_PT('alg_prd.dwd_strategy_inputdata_merge_di')
-- limit 1000;



-- select * from alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test
-- where ds=MAX_PT('alg_prd_dev.dwd_strategy_inputdata_merge_di_fruit_test')
-- and parent_category_name in ('保鲜','果蔬')
-- limit 1000
-- ;




-- select * from alg_prd_dev.ads_algo_fruit_vegetable_test
-- where ds=MAX_PT('alg_prd_dev.ads_algo_fruit_vegetable_test')
-- and material_code = '1001579'
-- and store_code= '110682';

-- select * from alg_prd.ads_scm_order_freq_conf_df
-- where hs = '2025062610'
-- and material_code = '1001579'
-- and pos_store_id = '402AB70A9677ACE2000163E06628F009';

