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
        d_11020035_cnt/bill_cnt dish_11020035_bill_rate,
        d_70000545_cnt/bill_cnt dish_70000545_bill_rate,
        d_90001344_cnt/bill_cnt dish_90001344_bill_rate,
        d_90002069_cnt/bill_cnt dish_90002069_bill_rate,
        d_90003943_cnt/bill_cnt dish_90003943_bill_rate,
        d_90004257_cnt/bill_cnt dish_90004257_bill_rate,
        d_90004346_cnt/bill_cnt dish_90004346_bill_rate,
        d_90004724_cnt/bill_cnt dish_90004724_bill_rate,
        d_90005083_cnt/bill_cnt dish_90005083_bill_rate,
        d_90005089_cnt/bill_cnt dish_90005089_bill_rate,
        d_90005091_cnt/bill_cnt dish_90005091_bill_rate,
        d_90005092_cnt/bill_cnt dish_90005092_bill_rate,
        d_90005096_cnt/bill_cnt dish_90005096_bill_rate,
        d_90005464_cnt/bill_cnt dish_90005464_bill_rate,
        d_90005466_cnt/bill_cnt dish_90005466_bill_rate,
        d_90005467_cnt/bill_cnt dish_90005467_bill_rate,
        d_90005468_cnt/bill_cnt dish_90005468_bill_rate,
        d_90005469_cnt/bill_cnt dish_90005469_bill_rate,
        d_90005470_cnt/bill_cnt dish_90005470_bill_rate,
        d_90005471_cnt/bill_cnt dish_90005471_bill_rate,
        d_90005658_cnt/bill_cnt dish_90005658_bill_rate,
        d_90005750_cnt/bill_cnt dish_90005750_bill_rate,
        d_90005763_cnt/bill_cnt dish_90005763_bill_rate,
        d_90005764_cnt/bill_cnt dish_90005764_bill_rate,
        d_90005783_cnt/bill_cnt dish_90005783_bill_rate,
        d_90005784_cnt/bill_cnt dish_90005784_bill_rate,
        d_90005950_cnt/bill_cnt dish_90005950_bill_rate,
        d_90005951_cnt/bill_cnt dish_90005951_bill_rate,
        d_90005952_cnt/bill_cnt dish_90005952_bill_rate,
        d_90006004_cnt/bill_cnt dish_90006004_bill_rate,
        d_90006009_cnt/bill_cnt dish_90006009_bill_rate,
        d_90006113_cnt/bill_cnt dish_90006113_bill_rate,
        d_90006164_cnt/bill_cnt dish_90006164_bill_rate,
        d_90006165_cnt/bill_cnt dish_90006165_bill_rate,
        d_90006423_cnt/bill_cnt dish_90006423_bill_rate,
        d_90006464_cnt/bill_cnt dish_90006464_bill_rate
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
        'd_11020035', dish_11020035_bill_rate,
        'd_70000545', dish_70000545_bill_rate,
        'd_90001344', dish_90001344_bill_rate,
        'd_90002069', dish_90002069_bill_rate,
        'd_90003943', dish_90003943_bill_rate,
        'd_90004257', dish_90004257_bill_rate,
        'd_90004346', dish_90004346_bill_rate,
        'd_90004724', dish_90004724_bill_rate,
        'd_90005083', dish_90005083_bill_rate,
        'd_90005089', dish_90005089_bill_rate,
        'd_90005091', dish_90005091_bill_rate,
        'd_90005092', dish_90005092_bill_rate,
        'd_90005096', dish_90005096_bill_rate,
        'd_90005464', dish_90005464_bill_rate,
        'd_90005466', dish_90005466_bill_rate,
        'd_90005467', dish_90005467_bill_rate,
        'd_90005468', dish_90005468_bill_rate,
        'd_90005469', dish_90005469_bill_rate,
        'd_90005470', dish_90005470_bill_rate,
        'd_90005471', dish_90005471_bill_rate,
        'd_90005658', dish_90005658_bill_rate,
        'd_90005750', dish_90005750_bill_rate,
        'd_90005763', dish_90005763_bill_rate,
        'd_90005764', dish_90005764_bill_rate,
        'd_90005783', dish_90005783_bill_rate,
        'd_90005784', dish_90005784_bill_rate,
        'd_90005950', dish_90005950_bill_rate,
        'd_90005951', dish_90005951_bill_rate,
        'd_90005952', dish_90005952_bill_rate,
        'd_90006004', dish_90006004_bill_rate,
        'd_90006009', dish_90006009_bill_rate,
        'd_90006113', dish_90006113_bill_rate,
        'd_90006164', dish_90006164_bill_rate,
        'd_90006165', dish_90006165_bill_rate,
        'd_90006423', dish_90006423_bill_rate,
        'd_90006464', dish_90006464_bill_rate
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
        d_11020035_cnt/bill_cnt dish_11020035_bill_rate,
        d_70000545_cnt/bill_cnt dish_70000545_bill_rate,
        d_90001344_cnt/bill_cnt dish_90001344_bill_rate,
        d_90002069_cnt/bill_cnt dish_90002069_bill_rate,
        d_90003943_cnt/bill_cnt dish_90003943_bill_rate,
        d_90004257_cnt/bill_cnt dish_90004257_bill_rate,
        d_90004346_cnt/bill_cnt dish_90004346_bill_rate,
        d_90004724_cnt/bill_cnt dish_90004724_bill_rate,
        d_90005083_cnt/bill_cnt dish_90005083_bill_rate,
        d_90005089_cnt/bill_cnt dish_90005089_bill_rate,
        d_90005091_cnt/bill_cnt dish_90005091_bill_rate,
        d_90005092_cnt/bill_cnt dish_90005092_bill_rate,
        d_90005096_cnt/bill_cnt dish_90005096_bill_rate,
        d_90005464_cnt/bill_cnt dish_90005464_bill_rate,
        d_90005466_cnt/bill_cnt dish_90005466_bill_rate,
        d_90005467_cnt/bill_cnt dish_90005467_bill_rate,
        d_90005468_cnt/bill_cnt dish_90005468_bill_rate,
        d_90005469_cnt/bill_cnt dish_90005469_bill_rate,
        d_90005470_cnt/bill_cnt dish_90005470_bill_rate,
        d_90005471_cnt/bill_cnt dish_90005471_bill_rate,
        d_90005658_cnt/bill_cnt dish_90005658_bill_rate,
        d_90005750_cnt/bill_cnt dish_90005750_bill_rate,
        d_90005763_cnt/bill_cnt dish_90005763_bill_rate,
        d_90005764_cnt/bill_cnt dish_90005764_bill_rate,
        d_90005783_cnt/bill_cnt dish_90005783_bill_rate,
        d_90005784_cnt/bill_cnt dish_90005784_bill_rate,
        d_90005950_cnt/bill_cnt dish_90005950_bill_rate,
        d_90005951_cnt/bill_cnt dish_90005951_bill_rate,
        d_90005952_cnt/bill_cnt dish_90005952_bill_rate,
        d_90006004_cnt/bill_cnt dish_90006004_bill_rate,
        d_90006009_cnt/bill_cnt dish_90006009_bill_rate,
        d_90006113_cnt/bill_cnt dish_90006113_bill_rate,
        d_90006164_cnt/bill_cnt dish_90006164_bill_rate,
        d_90006165_cnt/bill_cnt dish_90006165_bill_rate,
        d_90006423_cnt/bill_cnt dish_90006423_bill_rate,
        d_90006464_cnt/bill_cnt dish_90006464_bill_rate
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
'd_11020035', dish_11020035_bill_rate,
'd_70000545', dish_70000545_bill_rate,
'd_90001344', dish_90001344_bill_rate,
'd_90002069', dish_90002069_bill_rate,
'd_90003943', dish_90003943_bill_rate,
'd_90004257', dish_90004257_bill_rate,
'd_90004346', dish_90004346_bill_rate,
'd_90004724', dish_90004724_bill_rate,
'd_90005083', dish_90005083_bill_rate,
'd_90005089', dish_90005089_bill_rate,
'd_90005091', dish_90005091_bill_rate,
'd_90005092', dish_90005092_bill_rate,
'd_90005096', dish_90005096_bill_rate,
'd_90005464', dish_90005464_bill_rate,
'd_90005466', dish_90005466_bill_rate,
'd_90005467', dish_90005467_bill_rate,
'd_90005468', dish_90005468_bill_rate,
'd_90005469', dish_90005469_bill_rate,
'd_90005470', dish_90005470_bill_rate,
'd_90005471', dish_90005471_bill_rate,
'd_90005658', dish_90005658_bill_rate,
'd_90005750', dish_90005750_bill_rate,
'd_90005763', dish_90005763_bill_rate,
'd_90005764', dish_90005764_bill_rate,
'd_90005783', dish_90005783_bill_rate,
'd_90005784', dish_90005784_bill_rate,
'd_90005950', dish_90005950_bill_rate,
'd_90005951', dish_90005951_bill_rate,
'd_90005952', dish_90005952_bill_rate,
'd_90006004', dish_90006004_bill_rate,
'd_90006009', dish_90006009_bill_rate,
'd_90006113', dish_90006113_bill_rate,
'd_90006164', dish_90006164_bill_rate,
'd_90006165', dish_90006165_bill_rate,
'd_90006423', dish_90006423_bill_rate,
'd_90006464', dish_90006464_bill_rate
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