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
        d_11010011_cnt/bill_cnt dish_11010011_bill_rate,
        d_11010182_cnt/bill_cnt dish_11010182_bill_rate,
        d_11010183_cnt/bill_cnt dish_11010183_bill_rate,
        d_11010252_cnt/bill_cnt dish_11010252_bill_rate,
        d_11010292_cnt/bill_cnt dish_11010292_bill_rate,
        d_11010428_cnt/bill_cnt dish_11010428_bill_rate,
        d_70000078_cnt/bill_cnt dish_70000078_bill_rate,
        d_70000281_cnt/bill_cnt dish_70000281_bill_rate,
        d_70000467_cnt/bill_cnt dish_70000467_bill_rate,
        d_70000838_cnt/bill_cnt dish_70000838_bill_rate,
        d_70001779_cnt/bill_cnt dish_70001779_bill_rate,
        d_90000553_cnt/bill_cnt dish_90000553_bill_rate,
        d_90001607_cnt/bill_cnt dish_90001607_bill_rate,
        d_90001898_cnt/bill_cnt dish_90001898_bill_rate,
        d_90002771_cnt/bill_cnt dish_90002771_bill_rate,
        d_90003266_cnt/bill_cnt dish_90003266_bill_rate,
        d_90003501_cnt/bill_cnt dish_90003501_bill_rate,
        d_90003847_cnt/bill_cnt dish_90003847_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004216_cnt/bill_cnt dish_90004216_bill_rate,
        d_90004880_cnt/bill_cnt dish_90004880_bill_rate,
        d_90004956_cnt/bill_cnt dish_90004956_bill_rate,
        d_90004976_cnt/bill_cnt dish_90004976_bill_rate,
        d_90005026_cnt/bill_cnt dish_90005026_bill_rate,
        d_90005158_cnt/bill_cnt dish_90005158_bill_rate,
        d_90005159_cnt/bill_cnt dish_90005159_bill_rate,
        d_90005216_cnt/bill_cnt dish_90005216_bill_rate,
        d_90005377_cnt/bill_cnt dish_90005377_bill_rate,
        d_90005493_cnt/bill_cnt dish_90005493_bill_rate,
        d_90005495_cnt/bill_cnt dish_90005495_bill_rate,
        d_90005540_cnt/bill_cnt dish_90005540_bill_rate,
        d_90005571_cnt/bill_cnt dish_90005571_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005660_cnt/bill_cnt dish_90005660_bill_rate,
        d_90006021_cnt/bill_cnt dish_90006021_bill_rate,
        d_90006070_cnt/bill_cnt dish_90006070_bill_rate,
        d_90006166_cnt/bill_cnt dish_90006166_bill_rate,
        d_90006167_cnt/bill_cnt dish_90006167_bill_rate,
        d_90006168_cnt/bill_cnt dish_90006168_bill_rate,
        d_90006169_cnt/bill_cnt dish_90006169_bill_rate,
        d_90006185_cnt/bill_cnt dish_90006185_bill_rate,
        d_90006186_cnt/bill_cnt dish_90006186_bill_rate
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
        'd_11010011', dish_11010011_bill_rate,
'd_11010182', dish_11010182_bill_rate,
'd_11010183', dish_11010183_bill_rate,
'd_11010252', dish_11010252_bill_rate,
'd_11010292', dish_11010292_bill_rate,
'd_11010428', dish_11010428_bill_rate,
'd_70000078', dish_70000078_bill_rate,
'd_70000281', dish_70000281_bill_rate,
'd_70000467', dish_70000467_bill_rate,
'd_70000838', dish_70000838_bill_rate,
'd_70001779', dish_70001779_bill_rate,
'd_90000553', dish_90000553_bill_rate,
'd_90001607', dish_90001607_bill_rate,
'd_90001898', dish_90001898_bill_rate,
'd_90002771', dish_90002771_bill_rate,
'd_90003266', dish_90003266_bill_rate,
'd_90003501', dish_90003501_bill_rate,
'd_90003847', dish_90003847_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004216', dish_90004216_bill_rate,
'd_90004880', dish_90004880_bill_rate,
'd_90004956', dish_90004956_bill_rate,
'd_90004976', dish_90004976_bill_rate,
'd_90005026', dish_90005026_bill_rate,
'd_90005158', dish_90005158_bill_rate,
'd_90005159', dish_90005159_bill_rate,
'd_90005216', dish_90005216_bill_rate,
'd_90005377', dish_90005377_bill_rate,
'd_90005493', dish_90005493_bill_rate,
'd_90005495', dish_90005495_bill_rate,
'd_90005540', dish_90005540_bill_rate,
'd_90005571', dish_90005571_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005660', dish_90005660_bill_rate,
'd_90006021', dish_90006021_bill_rate,
'd_90006070', dish_90006070_bill_rate,
'd_90006166', dish_90006166_bill_rate,
'd_90006167', dish_90006167_bill_rate,
'd_90006168', dish_90006168_bill_rate,
'd_90006169', dish_90006169_bill_rate,
'd_90006185', dish_90006185_bill_rate,
'd_90006186', dish_90006186_bill_rate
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
        d_11010011_cnt/bill_cnt dish_11010011_bill_rate,
        d_11010182_cnt/bill_cnt dish_11010182_bill_rate,
        d_11010183_cnt/bill_cnt dish_11010183_bill_rate,
        d_11010252_cnt/bill_cnt dish_11010252_bill_rate,
        d_11010292_cnt/bill_cnt dish_11010292_bill_rate,
        d_11010428_cnt/bill_cnt dish_11010428_bill_rate,
        d_70000078_cnt/bill_cnt dish_70000078_bill_rate,
        d_70000281_cnt/bill_cnt dish_70000281_bill_rate,
        d_70000467_cnt/bill_cnt dish_70000467_bill_rate,
        d_70000838_cnt/bill_cnt dish_70000838_bill_rate,
        d_70001779_cnt/bill_cnt dish_70001779_bill_rate,
        d_90000553_cnt/bill_cnt dish_90000553_bill_rate,
        d_90001607_cnt/bill_cnt dish_90001607_bill_rate,
        d_90001898_cnt/bill_cnt dish_90001898_bill_rate,
        d_90002771_cnt/bill_cnt dish_90002771_bill_rate,
        d_90003266_cnt/bill_cnt dish_90003266_bill_rate,
        d_90003501_cnt/bill_cnt dish_90003501_bill_rate,
        d_90003847_cnt/bill_cnt dish_90003847_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004216_cnt/bill_cnt dish_90004216_bill_rate,
        d_90004880_cnt/bill_cnt dish_90004880_bill_rate,
        d_90004956_cnt/bill_cnt dish_90004956_bill_rate,
        d_90004976_cnt/bill_cnt dish_90004976_bill_rate,
        d_90005026_cnt/bill_cnt dish_90005026_bill_rate,
        d_90005158_cnt/bill_cnt dish_90005158_bill_rate,
        d_90005159_cnt/bill_cnt dish_90005159_bill_rate,
        d_90005216_cnt/bill_cnt dish_90005216_bill_rate,
        d_90005377_cnt/bill_cnt dish_90005377_bill_rate,
        d_90005493_cnt/bill_cnt dish_90005493_bill_rate,
        d_90005495_cnt/bill_cnt dish_90005495_bill_rate,
        d_90005540_cnt/bill_cnt dish_90005540_bill_rate,
        d_90005571_cnt/bill_cnt dish_90005571_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005660_cnt/bill_cnt dish_90005660_bill_rate,
        d_90006021_cnt/bill_cnt dish_90006021_bill_rate,
        d_90006070_cnt/bill_cnt dish_90006070_bill_rate,
        d_90006166_cnt/bill_cnt dish_90006166_bill_rate,
        d_90006167_cnt/bill_cnt dish_90006167_bill_rate,
        d_90006168_cnt/bill_cnt dish_90006168_bill_rate,
        d_90006169_cnt/bill_cnt dish_90006169_bill_rate,
        d_90006185_cnt/bill_cnt dish_90006185_bill_rate,
        d_90006186_cnt/bill_cnt dish_90006186_bill_rate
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
'd_11010011', dish_11010011_bill_rate,
'd_11010182', dish_11010182_bill_rate,
'd_11010183', dish_11010183_bill_rate,
'd_11010252', dish_11010252_bill_rate,
'd_11010292', dish_11010292_bill_rate,
'd_11010428', dish_11010428_bill_rate,
'd_70000078', dish_70000078_bill_rate,
'd_70000281', dish_70000281_bill_rate,
'd_70000467', dish_70000467_bill_rate,
'd_70000838', dish_70000838_bill_rate,
'd_70001779', dish_70001779_bill_rate,
'd_90000553', dish_90000553_bill_rate,
'd_90001607', dish_90001607_bill_rate,
'd_90001898', dish_90001898_bill_rate,
'd_90002771', dish_90002771_bill_rate,
'd_90003266', dish_90003266_bill_rate,
'd_90003501', dish_90003501_bill_rate,
'd_90003847', dish_90003847_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004216', dish_90004216_bill_rate,
'd_90004880', dish_90004880_bill_rate,
'd_90004956', dish_90004956_bill_rate,
'd_90004976', dish_90004976_bill_rate,
'd_90005026', dish_90005026_bill_rate,
'd_90005158', dish_90005158_bill_rate,
'd_90005159', dish_90005159_bill_rate,
'd_90005216', dish_90005216_bill_rate,
'd_90005377', dish_90005377_bill_rate,
'd_90005493', dish_90005493_bill_rate,
'd_90005495', dish_90005495_bill_rate,
'd_90005540', dish_90005540_bill_rate,
'd_90005571', dish_90005571_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005660', dish_90005660_bill_rate,
'd_90006021', dish_90006021_bill_rate,
'd_90006070', dish_90006070_bill_rate,
'd_90006166', dish_90006166_bill_rate,
'd_90006167', dish_90006167_bill_rate,
'd_90006168', dish_90006168_bill_rate,
'd_90006169', dish_90006169_bill_rate,
'd_90006185', dish_90006185_bill_rate,
'd_90006186', dish_90006186_bill_rate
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