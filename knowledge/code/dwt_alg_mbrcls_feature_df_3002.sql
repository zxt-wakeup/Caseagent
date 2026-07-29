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
----------------------------------------------- 3002 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3002, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3002'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
    )t1
    where nvl(mbr_id,'')!=''
    GROUP BY t1.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id ,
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
'd_0', dish_11020035_bill_rate,
'd_1', dish_70000545_bill_rate,
'd_2', dish_90001344_bill_rate,
'd_3', dish_90002069_bill_rate,
'd_4', dish_90003943_bill_rate,
'd_5', dish_90004257_bill_rate,
'd_6', dish_90004346_bill_rate,
'd_7', dish_90004724_bill_rate,
'd_8', dish_90005083_bill_rate,
'd_9', dish_90005089_bill_rate,
'd_10', dish_90005091_bill_rate,
'd_11', dish_90005092_bill_rate,
'd_12', dish_90005096_bill_rate,
'd_13', dish_90005464_bill_rate,
'd_14', dish_90005466_bill_rate,
'd_15', dish_90005467_bill_rate,
'd_16', dish_90005468_bill_rate,
'd_17', dish_90005469_bill_rate,
'd_18', dish_90005470_bill_rate,
'd_19', dish_90005471_bill_rate,
'd_20', dish_90005658_bill_rate,
'd_21', dish_90005750_bill_rate,
'd_22', dish_90005763_bill_rate,
'd_23', dish_90005764_bill_rate,
'd_24', dish_90005783_bill_rate,
'd_25', dish_90005784_bill_rate,
'd_26', dish_90005950_bill_rate,
'd_27', dish_90005951_bill_rate,
'd_28', dish_90005952_bill_rate,
'd_29', dish_90006004_bill_rate,
'd_30', dish_90006009_bill_rate,
'd_31', dish_90006113_bill_rate,
'd_32', dish_90006164_bill_rate,
'd_33', dish_90006165_bill_rate,
'd_34', dish_90006423_bill_rate,
'd_35', dish_90006464_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3002, data_type='candidate')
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
'd_0', dish_11020035_bill_rate,
'd_1', dish_70000545_bill_rate,
'd_2', dish_90001344_bill_rate,
'd_3', dish_90002069_bill_rate,
'd_4', dish_90003943_bill_rate,
'd_5', dish_90004257_bill_rate,
'd_6', dish_90004346_bill_rate,
'd_7', dish_90004724_bill_rate,
'd_8', dish_90005083_bill_rate,
'd_9', dish_90005089_bill_rate,
'd_10', dish_90005091_bill_rate,
'd_11', dish_90005092_bill_rate,
'd_12', dish_90005096_bill_rate,
'd_13', dish_90005464_bill_rate,
'd_14', dish_90005466_bill_rate,
'd_15', dish_90005467_bill_rate,
'd_16', dish_90005468_bill_rate,
'd_17', dish_90005469_bill_rate,
'd_18', dish_90005470_bill_rate,
'd_19', dish_90005471_bill_rate,
'd_20', dish_90005658_bill_rate,
'd_21', dish_90005750_bill_rate,
'd_22', dish_90005763_bill_rate,
'd_23', dish_90005764_bill_rate,
'd_24', dish_90005783_bill_rate,
'd_25', dish_90005784_bill_rate,
'd_26', dish_90005950_bill_rate,
'd_27', dish_90005951_bill_rate,
'd_28', dish_90005952_bill_rate,
'd_29', dish_90006004_bill_rate,
'd_30', dish_90006009_bill_rate,
'd_31', dish_90006113_bill_rate,
'd_32', dish_90006164_bill_rate,
'd_33', dish_90006165_bill_rate,
'd_34', dish_90006423_bill_rate,
'd_35', dish_90006464_bill_rate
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