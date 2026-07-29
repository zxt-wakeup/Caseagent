--@exclude_output=alg_prd.dwt_alg_mbrcls_feature_df
--odps sql 
--********************************************************************--
--创建时间:2025-08-07 14:59:09
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
----------------------------------------------- 3001 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3001, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3001'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
    )t1
    where nvl(mbr_id,'')!=''
    GROUP BY t1.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id,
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
        select mbr_id from base GROUP BY mbr_id
    ) a 
    INNER JOIN 
    alg_prd.ads_alg_user_trd_order_profile b on a.mbr_id=b.mbr_id
    where b.ds=MAX_PT('alg_prd.ads_alg_user_trd_order_profile')
)

SELECT 
  t1.mbr_id,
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
      
      -- 所有 dish_xxx_bill_rate 列
    'd_0', dish_09020080_bill_rate,
    'd_1', dish_09020417_bill_rate,
    'd_2', dish_09020461_bill_rate,
    'd_3', dish_09020517_bill_rate,
    'd_4', dish_70000277_bill_rate,
    'd_5', dish_70002045_bill_rate,
    'd_6', dish_90001191_bill_rate,
    'd_7', dish_90002013_bill_rate,
    'd_8', dish_90002014_bill_rate,
    'd_9', dish_90002079_bill_rate,
    'd_10', dish_90003587_bill_rate,
    'd_11', dish_90003812_bill_rate,
    'd_12', dish_90004029_bill_rate,
    'd_13', dish_90004044_bill_rate,
    'd_14', dish_90004337_bill_rate,
    'd_15', dish_90004507_bill_rate,
    'd_16', dish_90004508_bill_rate,
    'd_17', dish_90004988_bill_rate,
    'd_18', dish_90005016_bill_rate,
    'd_19', dish_90005044_bill_rate,
    'd_20', dish_90005046_bill_rate,
    'd_21', dish_90005047_bill_rate,
    'd_22', dish_90005058_bill_rate,
    'd_23', dish_90005106_bill_rate,
    'd_24', dish_90005135_bill_rate,
    'd_25', dish_90005141_bill_rate,
    'd_26', dish_90005329_bill_rate,
    'd_27', dish_90005342_bill_rate,
    'd_28', dish_90005532_bill_rate,
    'd_29', dish_90005817_bill_rate,
    'd_30', dish_90005954_bill_rate,
    'd_31', dish_90006234_bill_rate
    )
  ) AS dish_features_json
FROM 
mbr_dish_order_feature t1
LEFT JOIN (
    SELECT
        mbr_id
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
)t2 on t1.mbr_id=t2.mbr_id;

------------------------candidate------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3001, data_type='candidate')
WITH base as (
    SELECT 
        a.mbr_id
    from 
    (
        select mbr_id 
        from edw_prd.dwd_trd_pos_bill_di
        where ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 365), 'yyyymmdd')
            and store_type='大陆' and sales_mode=1 and busi_table_cou>0
        GROUP BY mbr_id
    ) a 
    LEFT ANTI JOIN 
    (
        select mbr_id
        from alg_prd.ads_alg_mbr_label_rec_pre_df
        where ds >= '${t_3}' 
        GROUP BY  mbr_id
    )b on a.mbr_id=b.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id,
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
        select mbr_id from base GROUP BY mbr_id
    ) a 
    INNER JOIN 
    alg_prd.ads_alg_user_trd_order_profile b on a.mbr_id=b.mbr_id
    where b.ds=MAX_PT('alg_prd.ads_alg_user_trd_order_profile')
)

SELECT 
  t1.mbr_id,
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
      
      -- 所有 dish_xxx_bill_rate 列
    'd_0', dish_09020080_bill_rate,
    'd_1', dish_09020417_bill_rate,
    'd_2', dish_09020461_bill_rate,
    'd_3', dish_09020517_bill_rate,
    'd_4', dish_70000277_bill_rate,
    'd_5', dish_70002045_bill_rate,
    'd_6', dish_90001191_bill_rate,
    'd_7', dish_90002013_bill_rate,
    'd_8', dish_90002014_bill_rate,
    'd_9', dish_90002079_bill_rate,
    'd_10', dish_90003587_bill_rate,
    'd_11', dish_90003812_bill_rate,
    'd_12', dish_90004029_bill_rate,
    'd_13', dish_90004044_bill_rate,
    'd_14', dish_90004337_bill_rate,
    'd_15', dish_90004507_bill_rate,
    'd_16', dish_90004508_bill_rate,
    'd_17', dish_90004988_bill_rate,
    'd_18', dish_90005016_bill_rate,
    'd_19', dish_90005044_bill_rate,
    'd_20', dish_90005046_bill_rate,
    'd_21', dish_90005047_bill_rate,
    'd_22', dish_90005058_bill_rate,
    'd_23', dish_90005106_bill_rate,
    'd_24', dish_90005135_bill_rate,
    'd_25', dish_90005141_bill_rate,
    'd_26', dish_90005329_bill_rate,
    'd_27', dish_90005342_bill_rate,
    'd_28', dish_90005532_bill_rate,
    'd_29', dish_90005817_bill_rate,
    'd_30', dish_90005954_bill_rate,
    'd_31', dish_90006234_bill_rate
    )
  ) AS dish_features_json
FROM 
mbr_dish_order_feature t1
LEFT JOIN (
    SELECT
        mbr_id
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
)t2 on t1.mbr_id=t2.mbr_id



-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwt_alg_mbrcls_feature_df(
-- 	mbr_id STRING,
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
-- 	 dish_features_json STRING) 
-- PARTITIONED BY (ds STRING, mbr_label STRING, data_type STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true') 
-- LIFECYCLE 3;