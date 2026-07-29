--@exclude_input=alg_prd.ads_alg_dish_recommend_base_data_history_agg_df
--@exclude_output=alg_prd.dwt_alg_mbr_label_rec_feature_df
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE alg_prd.dwt_alg_mbr_label_rec_feature_df PARTITION(ds='${bizdate}', data_type='train', mbr_label=${dish_category_code})
WITH base as (
    select a.mbr_id,${dish_category_code} label_id,label
    FROM (
        select a.mbr_id,SUM(bill_cnt) bill_cnt
        from alg_prd.ads_alg_mbr_label_rec_pre_df a 
        where ds>='${t_7}' and dish_label=${dish_category_code} and bill_cnt=1
        GROUP BY a.mbr_id
        HAVING bill_cnt=1
    )a INNER JOIN (
        select mbr_id,if(max(b.dish_category_code) is null,1,0) as label
        from 
            edw_prd.dwd_trd_order_di a 
        LEFT JOIN 
        (
            SELECT dish_code dish_code_b,dish_category_code
            FROM udi.src_feishu_dish_category_df
            WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') and dish_category_code=${dish_category_code}
            GROUP BY dish_code,dish_category_code
        )b ON a.dish_code = b.dish_code_b
        WHERE a.ds>='${t_7}'
        GROUP BY mbr_id
    )b on a.mbr_id=b.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id mbr_id_t1,
        last_bill_dt,
        first_bill_dt,
        dish_cnt,
        bill_cnt,
        mbr_schedule_name_1_cnt,
        mbr_schedule_name_2_cnt,
        mbr_schedule_name_3_cnt,
        d_10020005_cnt/bill_cnt dish_10020005_bill_rate,
        d_10020007_cnt/bill_cnt dish_10020007_bill_rate,
        d_10020009_cnt/bill_cnt dish_10020009_bill_rate,
        d_10020017_cnt/bill_cnt dish_10020017_bill_rate,
        d_10030017_cnt/bill_cnt dish_10030017_bill_rate,
        d_10030091_cnt/bill_cnt dish_10030091_bill_rate,
        d_10030093_cnt/bill_cnt dish_10030093_bill_rate,
        d_10030097_cnt/bill_cnt dish_10030097_bill_rate,
        d_10030191_cnt/bill_cnt dish_10030191_bill_rate,
        d_10030242_cnt/bill_cnt dish_10030242_bill_rate,
        d_10090020_cnt/bill_cnt dish_10090020_bill_rate,
        d_10090023_cnt/bill_cnt dish_10090023_bill_rate,
        d_10090024_cnt/bill_cnt dish_10090024_bill_rate,
        d_70000825_cnt/bill_cnt dish_70000825_bill_rate,
        d_70001150_cnt/bill_cnt dish_70001150_bill_rate,
        d_70001226_cnt/bill_cnt dish_70001226_bill_rate,
        d_70002523_cnt/bill_cnt dish_70002523_bill_rate,
        d_70002898_cnt/bill_cnt dish_70002898_bill_rate,
        d_90000175_cnt/bill_cnt dish_90000175_bill_rate,
        d_90003056_cnt/bill_cnt dish_90003056_bill_rate,
        d_90003324_cnt/bill_cnt dish_90003324_bill_rate,
        d_90003543_cnt/bill_cnt dish_90003543_bill_rate,
        d_90003656_cnt/bill_cnt dish_90003656_bill_rate,
        d_90003967_cnt/bill_cnt dish_90003967_bill_rate,
        d_90004335_cnt/bill_cnt dish_90004335_bill_rate,
        d_90004825_cnt/bill_cnt dish_90004825_bill_rate,
        d_90004975_cnt/bill_cnt dish_90004975_bill_rate,
        d_90005057_cnt/bill_cnt dish_90005057_bill_rate,
        d_90005064_cnt/bill_cnt dish_90005064_bill_rate,
        d_90005109_cnt/bill_cnt dish_90005109_bill_rate,
        d_90005157_cnt/bill_cnt dish_90005157_bill_rate,
        d_90005496_cnt/bill_cnt dish_90005496_bill_rate,
        d_90005628_cnt/bill_cnt dish_90005628_bill_rate,
        d_90005665_cnt/bill_cnt dish_90005665_bill_rate
    FROM (
        select mbr_id
        from base 
        GROUP BY mbr_id
    ) a 
    INNER JOIN 
    alg_prd.ads_alg_user_trd_order_profile b on a.mbr_id=b.mbr_id
    where b.ds=MAX_PT('alg_prd.ads_alg_user_trd_order_profile')
),
mbr_feature as (
    SELECT 
    t1.*,
    t2.*
    FROM 
    mbr_dish_order_feature t1
    LEFT JOIN (
        SELECT
            mbr_id mbr_id_t2
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_level_code'),'0') mbr_level_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.belong_store_code'),'0') belong_store_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.area_city_id'),'0') area_city_id
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.pro_id'),'0') pro_id
            
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.age_stage'),'0') age_stage
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_sex_code'),'0') mbr_sex_code

            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_count'),0) store_last_30_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_money'),0) store_last_30_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_count'),0) store_last_30_day_bill_money_avg
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_count'),0) store_last_90_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_money'),0) store_last_90_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_count'),0) store_last_90_day_bill_money_avg
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0) store_last_365_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_money'),0) store_last_365_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0) store_last_365_day_bill_money_avg

            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.overall_sleeping_days'),0) overall_sleeping_days
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_day_team_building_bill_count'),0) last_365_day_team_building_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_day_children_bill_count'),0) last_365_day_children_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_bill_avg_interval_days'),0) last_365_bill_avg_interval_days

            ,nvl(GET_JSON_OBJECT(pos_feature,'$.is_stu'),0) is_stu
            ,nvl(GET_JSON_OBJECT(pos_feature,'$.person_cou_avg'),0) person_cou_avg
        FROM alg_prd.ads_alg_user_profile a 
        WHERE ds=MAX_PT('alg_prd.ads_alg_user_profile') 
    )t2 on t1.mbr_id_t1=t2.mbr_id_t2
)
 
SELECT 
  mbr_id,
  label,
  last_bill_dt,
  first_bill_dt,
  dish_cnt,
  bill_cnt,
  mbr_schedule_name_1_cnt,
  mbr_schedule_name_2_cnt,
  mbr_schedule_name_3_cnt,
  mbr_level_code,
  belong_store_code,
  area_city_id,
  pro_id,
  age_stage,
  mbr_sex_code,
  store_last_30_day_bill_count,
  store_last_30_day_bill_money,
  store_last_30_day_bill_money_avg,
  store_last_90_day_bill_count,
  store_last_90_day_bill_money,
  store_last_90_day_bill_money_avg,
  store_last_365_day_bill_count,
  store_last_365_day_bill_money,
  store_last_365_day_bill_money_avg,
  overall_sleeping_days,
  last_365_day_team_building_bill_count,
  last_365_day_children_bill_count,
  last_365_bill_avg_interval_days,
  is_stu,
  person_cou_avg,
  TO_JSON(
    NAMED_STRUCT(
 'd_10020005', dish_10020005_bill_rate,
'd_10020007', dish_10020007_bill_rate,
'd_10020009', dish_10020009_bill_rate,
'd_10020017', dish_10020017_bill_rate,
'd_10030017', dish_10030017_bill_rate,
'd_10030091', dish_10030091_bill_rate,
'd_10030093', dish_10030093_bill_rate,
'd_10030097', dish_10030097_bill_rate,
'd_10030191', dish_10030191_bill_rate,
'd_10030242', dish_10030242_bill_rate,
'd_10090020', dish_10090020_bill_rate,
'd_10090023', dish_10090023_bill_rate,
'd_10090024', dish_10090024_bill_rate,
'd_70000825', dish_70000825_bill_rate,
'd_70001150', dish_70001150_bill_rate,
'd_70001226', dish_70001226_bill_rate,
'd_70002523', dish_70002523_bill_rate,
'd_70002898', dish_70002898_bill_rate,
'd_90000175', dish_90000175_bill_rate,
'd_90003056', dish_90003056_bill_rate,
'd_90003324', dish_90003324_bill_rate,
'd_90003543', dish_90003543_bill_rate,
'd_90003656', dish_90003656_bill_rate,
'd_90003967', dish_90003967_bill_rate,
'd_90004335', dish_90004335_bill_rate,
'd_90004825', dish_90004825_bill_rate,
'd_90004975', dish_90004975_bill_rate,
'd_90005057', dish_90005057_bill_rate,
'd_90005064', dish_90005064_bill_rate,
'd_90005109', dish_90005109_bill_rate,
'd_90005157', dish_90005157_bill_rate,
'd_90005496', dish_90005496_bill_rate,
'd_90005628', dish_90005628_bill_rate,
'd_90005665', dish_90005665_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1;


INSERT OVERWRITE alg_prd.dwt_alg_mbr_label_rec_feature_df PARTITION(ds='${bizdate}', data_type='predict', mbr_label=${dish_category_code})
WITH 
base as (
    select a.mbr_id,0 label
    from alg_prd.ads_alg_mbr_label_rec_pre_df a 
    where ds='${bizdate}' and dish_label=${dish_category_code} and bill_cnt=1
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id mbr_id_t1,
        last_bill_dt,
        first_bill_dt,
        dish_cnt,
        bill_cnt,
        mbr_schedule_name_1_cnt,
        mbr_schedule_name_2_cnt,
        mbr_schedule_name_3_cnt,
        d_10020005_cnt/bill_cnt dish_10020005_bill_rate,
        d_10020007_cnt/bill_cnt dish_10020007_bill_rate,
        d_10020009_cnt/bill_cnt dish_10020009_bill_rate,
        d_10020017_cnt/bill_cnt dish_10020017_bill_rate,
        d_10030017_cnt/bill_cnt dish_10030017_bill_rate,
        d_10030091_cnt/bill_cnt dish_10030091_bill_rate,
        d_10030093_cnt/bill_cnt dish_10030093_bill_rate,
        d_10030097_cnt/bill_cnt dish_10030097_bill_rate,
        d_10030191_cnt/bill_cnt dish_10030191_bill_rate,
        d_10030242_cnt/bill_cnt dish_10030242_bill_rate,
        d_10090020_cnt/bill_cnt dish_10090020_bill_rate,
        d_10090023_cnt/bill_cnt dish_10090023_bill_rate,
        d_10090024_cnt/bill_cnt dish_10090024_bill_rate,
        d_70000825_cnt/bill_cnt dish_70000825_bill_rate,
        d_70001150_cnt/bill_cnt dish_70001150_bill_rate,
        d_70001226_cnt/bill_cnt dish_70001226_bill_rate,
        d_70002523_cnt/bill_cnt dish_70002523_bill_rate,
        d_70002898_cnt/bill_cnt dish_70002898_bill_rate,
        d_90000175_cnt/bill_cnt dish_90000175_bill_rate,
        d_90003056_cnt/bill_cnt dish_90003056_bill_rate,
        d_90003324_cnt/bill_cnt dish_90003324_bill_rate,
        d_90003543_cnt/bill_cnt dish_90003543_bill_rate,
        d_90003656_cnt/bill_cnt dish_90003656_bill_rate,
        d_90003967_cnt/bill_cnt dish_90003967_bill_rate,
        d_90004335_cnt/bill_cnt dish_90004335_bill_rate,
        d_90004825_cnt/bill_cnt dish_90004825_bill_rate,
        d_90004975_cnt/bill_cnt dish_90004975_bill_rate,
        d_90005057_cnt/bill_cnt dish_90005057_bill_rate,
        d_90005064_cnt/bill_cnt dish_90005064_bill_rate,
        d_90005109_cnt/bill_cnt dish_90005109_bill_rate,
        d_90005157_cnt/bill_cnt dish_90005157_bill_rate,
        d_90005496_cnt/bill_cnt dish_90005496_bill_rate,
        d_90005628_cnt/bill_cnt dish_90005628_bill_rate,
        d_90005665_cnt/bill_cnt dish_90005665_bill_rate
    FROM (
        select mbr_id
        from base 
        GROUP BY mbr_id
    ) a 
    INNER JOIN 
    alg_prd.ads_alg_user_trd_order_profile b on a.mbr_id=b.mbr_id
    where b.ds=MAX_PT('alg_prd.ads_alg_user_trd_order_profile')
),
mbr_feature as (
    SELECT 
    t1.*,
    t2.*
    FROM 
    mbr_dish_order_feature t1
    LEFT JOIN (
        SELECT
            mbr_id mbr_id_t2
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_level_code'),'0') mbr_level_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.belong_store_code'),'0') belong_store_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.area_city_id'),'0') area_city_id
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.pro_id'),'0') pro_id
            
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.age_stage'),'0') age_stage
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_sex_code'),'0') mbr_sex_code
            
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.pos_7_cnt_table'),0) pos_7_cnt_table
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_count'),0) store_last_30_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_money'),0) store_last_30_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_count'),0) store_last_30_day_bill_money_avg
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_count'),0) store_last_90_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_money'),0) store_last_90_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_count'),0) store_last_90_day_bill_money_avg
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0) store_last_365_day_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_money'),0) store_last_365_day_bill_money
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_money'),0)/nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0) store_last_365_day_bill_money_avg

            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.overall_sleeping_days'),0) overall_sleeping_days
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_day_team_building_bill_count'),0) last_365_day_team_building_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_day_children_bill_count'),0) last_365_day_children_bill_count
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_bill_avg_interval_days'),0) last_365_bill_avg_interval_days

            ,nvl(GET_JSON_OBJECT(pos_feature,'$.is_stu'),0) is_stu
            ,nvl(GET_JSON_OBJECT(pos_feature,'$.person_cou_avg'),0) person_cou_avg
        FROM alg_prd.ads_alg_user_profile a 
        WHERE ds=MAX_PT('alg_prd.ads_alg_user_profile') 
    )t2 on t1.mbr_id_t1=t2.mbr_id_t2
)
 
SELECT 
  mbr_id,
  label,
  last_bill_dt,
  first_bill_dt,
  dish_cnt,
  bill_cnt,
  mbr_schedule_name_1_cnt,
  mbr_schedule_name_2_cnt,
  mbr_schedule_name_3_cnt,
  mbr_level_code,
  belong_store_code,
  area_city_id,
  pro_id,
  age_stage,
  mbr_sex_code,
  store_last_30_day_bill_count,
  store_last_30_day_bill_money,
  store_last_30_day_bill_money_avg,
  store_last_90_day_bill_count,
  store_last_90_day_bill_money,
  store_last_90_day_bill_money_avg,
  store_last_365_day_bill_count,
  store_last_365_day_bill_money,
  store_last_365_day_bill_money_avg,
  overall_sleeping_days,
  last_365_day_team_building_bill_count,
  last_365_day_children_bill_count,
  last_365_bill_avg_interval_days,
  is_stu,
  person_cou_avg,
  TO_JSON(
    NAMED_STRUCT(
'd_10020005', dish_10020005_bill_rate,
'd_10020007', dish_10020007_bill_rate,
'd_10020009', dish_10020009_bill_rate,
'd_10020017', dish_10020017_bill_rate,
'd_10030017', dish_10030017_bill_rate,
'd_10030091', dish_10030091_bill_rate,
'd_10030093', dish_10030093_bill_rate,
'd_10030097', dish_10030097_bill_rate,
'd_10030191', dish_10030191_bill_rate,
'd_10030242', dish_10030242_bill_rate,
'd_10090020', dish_10090020_bill_rate,
'd_10090023', dish_10090023_bill_rate,
'd_10090024', dish_10090024_bill_rate,
'd_70000825', dish_70000825_bill_rate,
'd_70001150', dish_70001150_bill_rate,
'd_70001226', dish_70001226_bill_rate,
'd_70002523', dish_70002523_bill_rate,
'd_70002898', dish_70002898_bill_rate,
'd_90000175', dish_90000175_bill_rate,
'd_90003056', dish_90003056_bill_rate,
'd_90003324', dish_90003324_bill_rate,
'd_90003543', dish_90003543_bill_rate,
'd_90003656', dish_90003656_bill_rate,
'd_90003967', dish_90003967_bill_rate,
'd_90004335', dish_90004335_bill_rate,
'd_90004825', dish_90004825_bill_rate,
'd_90004975', dish_90004975_bill_rate,
'd_90005057', dish_90005057_bill_rate,
'd_90005064', dish_90005064_bill_rate,
'd_90005109', dish_90005109_bill_rate,
'd_90005157', dish_90005157_bill_rate,
'd_90005496', dish_90005496_bill_rate,
'd_90005628', dish_90005628_bill_rate,
'd_90005665', dish_90005665_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
;


-- CREATE TABLE IF NOT EXISTS dwt_alg_mbr_label_rec_feature_df(
-- 	mbr_id STRING,
-- 	 label INT,
-- 	 last_bill_dt STRING,
-- 	 first_bill_dt STRING,
-- 	 dish_cnt BIGINT,
-- 	 bill_cnt BIGINT,
-- 	 mbr_schedule_name_1_cnt BIGINT,
-- 	 mbr_schedule_name_2_cnt BIGINT,
-- 	 mbr_schedule_name_3_cnt BIGINT,
-- 	 mbr_level_code STRING,
-- 	 belong_store_code STRING,
-- 	 area_city_id STRING,
-- 	 pro_id STRING,
-- 	 age_stage STRING,
-- 	 mbr_sex_code STRING,
-- 	 store_last_30_day_bill_count STRING,
-- 	 store_last_30_day_bill_money STRING,
-- 	 store_last_30_day_bill_money_avg DOUBLE,
-- 	 store_last_90_day_bill_count STRING,
-- 	 store_last_90_day_bill_money STRING,
-- 	 store_last_90_day_bill_money_avg DOUBLE,
-- 	 store_last_365_day_bill_count STRING,
-- 	 store_last_365_day_bill_money STRING,
-- 	 store_last_365_day_bill_money_avg DOUBLE,
-- 	 overall_sleeping_days STRING,
-- 	 last_365_day_team_building_bill_count STRING,
-- 	 last_365_day_children_bill_count STRING,
-- 	 last_365_bill_avg_interval_days STRING,
-- 	 is_stu STRING,
-- 	 person_cou_avg STRING,
-- 	 dish_feature STRING) 
-- PARTITIONED BY (ds STRING, data_type STRING,mbr_label STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true') 
-- LIFECYCLE 10;