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
        d_09020080_cnt/bill_cnt dish_09020080_bill_rate,
        d_09020417_cnt/bill_cnt dish_09020417_bill_rate,
        d_09020461_cnt/bill_cnt dish_09020461_bill_rate,
        d_09020517_cnt/bill_cnt dish_09020517_bill_rate,
        d_70000277_cnt/bill_cnt dish_70000277_bill_rate,
        d_70002045_cnt/bill_cnt dish_70002045_bill_rate,
        d_90001191_cnt/bill_cnt dish_90001191_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002014_cnt/bill_cnt dish_90002014_bill_rate,
        d_90002079_cnt/bill_cnt dish_90002079_bill_rate,
        d_90003587_cnt/bill_cnt dish_90003587_bill_rate,
        d_90003812_cnt/bill_cnt dish_90003812_bill_rate,
        d_90004029_cnt/bill_cnt dish_90004029_bill_rate,
        d_90004044_cnt/bill_cnt dish_90004044_bill_rate,
        d_90004337_cnt/bill_cnt dish_90004337_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004508_cnt/bill_cnt dish_90004508_bill_rate,
        d_90004988_cnt/bill_cnt dish_90004988_bill_rate,
        d_90005016_cnt/bill_cnt dish_90005016_bill_rate,
        d_90005044_cnt/bill_cnt dish_90005044_bill_rate,
        d_90005046_cnt/bill_cnt dish_90005046_bill_rate,
        d_90005047_cnt/bill_cnt dish_90005047_bill_rate,
        d_90005058_cnt/bill_cnt dish_90005058_bill_rate,
        d_90005106_cnt/bill_cnt dish_90005106_bill_rate,
        d_90005135_cnt/bill_cnt dish_90005135_bill_rate,
        d_90005141_cnt/bill_cnt dish_90005141_bill_rate,
        d_90005329_cnt/bill_cnt dish_90005329_bill_rate,
        d_90005342_cnt/bill_cnt dish_90005342_bill_rate,
        d_90005532_cnt/bill_cnt dish_90005532_bill_rate,
        d_90005817_cnt/bill_cnt dish_90005817_bill_rate,
        d_90005954_cnt/bill_cnt dish_90005954_bill_rate,
        d_90006234_cnt/bill_cnt dish_90006234_bill_rate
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
        'd_09020080', dish_09020080_bill_rate,
'd_09020417', dish_09020417_bill_rate,
'd_09020461', dish_09020461_bill_rate,
'd_09020517', dish_09020517_bill_rate,
'd_70000277', dish_70000277_bill_rate,
'd_70002045', dish_70002045_bill_rate,
'd_90001191', dish_90001191_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002014', dish_90002014_bill_rate,
'd_90002079', dish_90002079_bill_rate,
'd_90003587', dish_90003587_bill_rate,
'd_90003812', dish_90003812_bill_rate,
'd_90004029', dish_90004029_bill_rate,
'd_90004044', dish_90004044_bill_rate,
'd_90004337', dish_90004337_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004508', dish_90004508_bill_rate,
'd_90004988', dish_90004988_bill_rate,
'd_90005016', dish_90005016_bill_rate,
'd_90005044', dish_90005044_bill_rate,
'd_90005046', dish_90005046_bill_rate,
'd_90005047', dish_90005047_bill_rate,
'd_90005058', dish_90005058_bill_rate,
'd_90005106', dish_90005106_bill_rate,
'd_90005135', dish_90005135_bill_rate,
'd_90005141', dish_90005141_bill_rate,
'd_90005329', dish_90005329_bill_rate,
'd_90005342', dish_90005342_bill_rate,
'd_90005532', dish_90005532_bill_rate,
'd_90005817', dish_90005817_bill_rate,
'd_90005954', dish_90005954_bill_rate,
'd_90006234', dish_90006234_bill_rate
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
        d_09020080_cnt/bill_cnt dish_09020080_bill_rate,
        d_09020417_cnt/bill_cnt dish_09020417_bill_rate,
        d_09020461_cnt/bill_cnt dish_09020461_bill_rate,
        d_09020517_cnt/bill_cnt dish_09020517_bill_rate,
        d_70000277_cnt/bill_cnt dish_70000277_bill_rate,
        d_70002045_cnt/bill_cnt dish_70002045_bill_rate,
        d_90001191_cnt/bill_cnt dish_90001191_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002014_cnt/bill_cnt dish_90002014_bill_rate,
        d_90002079_cnt/bill_cnt dish_90002079_bill_rate,
        d_90003587_cnt/bill_cnt dish_90003587_bill_rate,
        d_90003812_cnt/bill_cnt dish_90003812_bill_rate,
        d_90004029_cnt/bill_cnt dish_90004029_bill_rate,
        d_90004044_cnt/bill_cnt dish_90004044_bill_rate,
        d_90004337_cnt/bill_cnt dish_90004337_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004508_cnt/bill_cnt dish_90004508_bill_rate,
        d_90004988_cnt/bill_cnt dish_90004988_bill_rate,
        d_90005016_cnt/bill_cnt dish_90005016_bill_rate,
        d_90005044_cnt/bill_cnt dish_90005044_bill_rate,
        d_90005046_cnt/bill_cnt dish_90005046_bill_rate,
        d_90005047_cnt/bill_cnt dish_90005047_bill_rate,
        d_90005058_cnt/bill_cnt dish_90005058_bill_rate,
        d_90005106_cnt/bill_cnt dish_90005106_bill_rate,
        d_90005135_cnt/bill_cnt dish_90005135_bill_rate,
        d_90005141_cnt/bill_cnt dish_90005141_bill_rate,
        d_90005329_cnt/bill_cnt dish_90005329_bill_rate,
        d_90005342_cnt/bill_cnt dish_90005342_bill_rate,
        d_90005532_cnt/bill_cnt dish_90005532_bill_rate,
        d_90005817_cnt/bill_cnt dish_90005817_bill_rate,
        d_90005954_cnt/bill_cnt dish_90005954_bill_rate,
        d_90006234_cnt/bill_cnt dish_90006234_bill_rate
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
'd_09020080', dish_09020080_bill_rate,
'd_09020417', dish_09020417_bill_rate,
'd_09020461', dish_09020461_bill_rate,
'd_09020517', dish_09020517_bill_rate,
'd_70000277', dish_70000277_bill_rate,
'd_70002045', dish_70002045_bill_rate,
'd_90001191', dish_90001191_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002014', dish_90002014_bill_rate,
'd_90002079', dish_90002079_bill_rate,
'd_90003587', dish_90003587_bill_rate,
'd_90003812', dish_90003812_bill_rate,
'd_90004029', dish_90004029_bill_rate,
'd_90004044', dish_90004044_bill_rate,
'd_90004337', dish_90004337_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004508', dish_90004508_bill_rate,
'd_90004988', dish_90004988_bill_rate,
'd_90005016', dish_90005016_bill_rate,
'd_90005044', dish_90005044_bill_rate,
'd_90005046', dish_90005046_bill_rate,
'd_90005047', dish_90005047_bill_rate,
'd_90005058', dish_90005058_bill_rate,
'd_90005106', dish_90005106_bill_rate,
'd_90005135', dish_90005135_bill_rate,
'd_90005141', dish_90005141_bill_rate,
'd_90005329', dish_90005329_bill_rate,
'd_90005342', dish_90005342_bill_rate,
'd_90005532', dish_90005532_bill_rate,
'd_90005817', dish_90005817_bill_rate,
'd_90005954', dish_90005954_bill_rate,
'd_90006234', dish_90006234_bill_rate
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