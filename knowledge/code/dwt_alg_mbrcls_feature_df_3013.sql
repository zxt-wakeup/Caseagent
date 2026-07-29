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
----------------------------------------------- 3013 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3013, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3013'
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
        d_09010206_cnt/bill_cnt dish_09010206_bill_rate,
        d_70001216_cnt/bill_cnt dish_70001216_bill_rate,
        d_90001418_cnt/bill_cnt dish_90001418_bill_rate,
        d_90001423_cnt/bill_cnt dish_90001423_bill_rate,
        d_90001866_cnt/bill_cnt dish_90001866_bill_rate,
        d_90001868_cnt/bill_cnt dish_90001868_bill_rate,
        d_90001870_cnt/bill_cnt dish_90001870_bill_rate,
        d_90001871_cnt/bill_cnt dish_90001871_bill_rate,
        d_90001872_cnt/bill_cnt dish_90001872_bill_rate,
        d_90001873_cnt/bill_cnt dish_90001873_bill_rate,
        d_90001874_cnt/bill_cnt dish_90001874_bill_rate,
        d_90001875_cnt/bill_cnt dish_90001875_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002014_cnt/bill_cnt dish_90002014_bill_rate,
        d_90002483_cnt/bill_cnt dish_90002483_bill_rate,
        d_90002484_cnt/bill_cnt dish_90002484_bill_rate,
        d_90002485_cnt/bill_cnt dish_90002485_bill_rate,
        d_90002486_cnt/bill_cnt dish_90002486_bill_rate,
        d_90002487_cnt/bill_cnt dish_90002487_bill_rate,
        d_90002488_cnt/bill_cnt dish_90002488_bill_rate,
        d_90002489_cnt/bill_cnt dish_90002489_bill_rate,
        d_90002492_cnt/bill_cnt dish_90002492_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003887_cnt/bill_cnt dish_90003887_bill_rate,
        d_90004278_cnt/bill_cnt dish_90004278_bill_rate,
        d_90004279_cnt/bill_cnt dish_90004279_bill_rate,
        d_90004280_cnt/bill_cnt dish_90004280_bill_rate,
        d_90004282_cnt/bill_cnt dish_90004282_bill_rate,
        d_90004286_cnt/bill_cnt dish_90004286_bill_rate,
        d_90004292_cnt/bill_cnt dish_90004292_bill_rate,
        d_90004293_cnt/bill_cnt dish_90004293_bill_rate,
        d_90004294_cnt/bill_cnt dish_90004294_bill_rate,
        d_90004338_cnt/bill_cnt dish_90004338_bill_rate,
        d_90004495_cnt/bill_cnt dish_90004495_bill_rate,
        d_90004496_cnt/bill_cnt dish_90004496_bill_rate,
        d_90004497_cnt/bill_cnt dish_90004497_bill_rate,
        d_90004499_cnt/bill_cnt dish_90004499_bill_rate,
        d_90004500_cnt/bill_cnt dish_90004500_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004508_cnt/bill_cnt dish_90004508_bill_rate,
        d_90004658_cnt/bill_cnt dish_90004658_bill_rate,
        d_90004659_cnt/bill_cnt dish_90004659_bill_rate,
        d_90004774_cnt/bill_cnt dish_90004774_bill_rate,
        d_90004777_cnt/bill_cnt dish_90004777_bill_rate,
        d_90004789_cnt/bill_cnt dish_90004789_bill_rate,
        d_90004790_cnt/bill_cnt dish_90004790_bill_rate,
        d_90004793_cnt/bill_cnt dish_90004793_bill_rate,
        d_90004795_cnt/bill_cnt dish_90004795_bill_rate,
        d_90004798_cnt/bill_cnt dish_90004798_bill_rate,
        d_90004875_cnt/bill_cnt dish_90004875_bill_rate,
        d_90005121_cnt/bill_cnt dish_90005121_bill_rate,
        d_90005386_cnt/bill_cnt dish_90005386_bill_rate,
        d_90005387_cnt/bill_cnt dish_90005387_bill_rate,
        d_90005456_cnt/bill_cnt dish_90005456_bill_rate,
        d_90005458_cnt/bill_cnt dish_90005458_bill_rate,
        d_90005462_cnt/bill_cnt dish_90005462_bill_rate,
        d_90005520_cnt/bill_cnt dish_90005520_bill_rate,
        d_90005523_cnt/bill_cnt dish_90005523_bill_rate,
        d_90005524_cnt/bill_cnt dish_90005524_bill_rate,
        d_90005528_cnt/bill_cnt dish_90005528_bill_rate,
        d_90005616_cnt/bill_cnt dish_90005616_bill_rate,
        d_90005821_cnt/bill_cnt dish_90005821_bill_rate,
        d_90005822_cnt/bill_cnt dish_90005822_bill_rate,
        d_90005823_cnt/bill_cnt dish_90005823_bill_rate,
        d_90005824_cnt/bill_cnt dish_90005824_bill_rate,
        d_90005877_cnt/bill_cnt dish_90005877_bill_rate,
        d_90005932_cnt/bill_cnt dish_90005932_bill_rate,
        d_90005971_cnt/bill_cnt dish_90005971_bill_rate,
        d_90006176_cnt/bill_cnt dish_90006176_bill_rate,
        d_90006368_cnt/bill_cnt dish_90006368_bill_rate,
        d_90006370_cnt/bill_cnt dish_90006370_bill_rate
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
'd_0', dish_09010206_bill_rate,
'd_1', dish_70001216_bill_rate,
'd_2', dish_90001418_bill_rate,
'd_3', dish_90001423_bill_rate,
'd_4', dish_90001866_bill_rate,
'd_5', dish_90001868_bill_rate,
'd_6', dish_90001870_bill_rate,
'd_7', dish_90001871_bill_rate,
'd_8', dish_90001872_bill_rate,
'd_9', dish_90001873_bill_rate,
'd_10', dish_90001874_bill_rate,
'd_11', dish_90001875_bill_rate,
'd_12', dish_90002013_bill_rate,
'd_13', dish_90002014_bill_rate,
'd_14', dish_90002483_bill_rate,
'd_15', dish_90002484_bill_rate,
'd_16', dish_90002485_bill_rate,
'd_17', dish_90002486_bill_rate,
'd_18', dish_90002487_bill_rate,
'd_19', dish_90002488_bill_rate,
'd_20', dish_90002489_bill_rate,
'd_21', dish_90002492_bill_rate,
'd_22', dish_90003886_bill_rate,
'd_23', dish_90003887_bill_rate,
'd_24', dish_90004278_bill_rate,
'd_25', dish_90004279_bill_rate,
'd_26', dish_90004280_bill_rate,
'd_27', dish_90004282_bill_rate,
'd_28', dish_90004286_bill_rate,
'd_29', dish_90004292_bill_rate,
'd_30', dish_90004293_bill_rate,
'd_31', dish_90004294_bill_rate,
'd_32', dish_90004338_bill_rate,
'd_33', dish_90004495_bill_rate,
'd_34', dish_90004496_bill_rate,
'd_35', dish_90004497_bill_rate,
'd_36', dish_90004499_bill_rate,
'd_37', dish_90004500_bill_rate,
'd_38', dish_90004507_bill_rate,
'd_39', dish_90004508_bill_rate,
'd_40', dish_90004658_bill_rate,
'd_41', dish_90004659_bill_rate,
'd_42', dish_90004774_bill_rate,
'd_43', dish_90004777_bill_rate,
'd_44', dish_90004789_bill_rate,
'd_45', dish_90004790_bill_rate,
'd_46', dish_90004793_bill_rate,
'd_47', dish_90004795_bill_rate,
'd_48', dish_90004798_bill_rate,
'd_49', dish_90004875_bill_rate,
'd_50', dish_90005121_bill_rate,
'd_51', dish_90005386_bill_rate,
'd_52', dish_90005387_bill_rate,
'd_53', dish_90005456_bill_rate,
'd_54', dish_90005458_bill_rate,
'd_55', dish_90005462_bill_rate,
'd_56', dish_90005520_bill_rate,
'd_57', dish_90005523_bill_rate,
'd_58', dish_90005524_bill_rate,
'd_59', dish_90005528_bill_rate,
'd_60', dish_90005616_bill_rate,
'd_61', dish_90005821_bill_rate,
'd_62', dish_90005822_bill_rate,
'd_63', dish_90005823_bill_rate,
'd_64', dish_90005824_bill_rate,
'd_65', dish_90005877_bill_rate,
'd_66', dish_90005932_bill_rate,
'd_67', dish_90005971_bill_rate,
'd_68', dish_90006176_bill_rate,
'd_69', dish_90006368_bill_rate,
'd_70', dish_90006370_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3013, data_type='candidate')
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
        d_09010206_cnt/bill_cnt dish_09010206_bill_rate,
        d_70001216_cnt/bill_cnt dish_70001216_bill_rate,
        d_90001418_cnt/bill_cnt dish_90001418_bill_rate,
        d_90001423_cnt/bill_cnt dish_90001423_bill_rate,
        d_90001866_cnt/bill_cnt dish_90001866_bill_rate,
        d_90001868_cnt/bill_cnt dish_90001868_bill_rate,
        d_90001870_cnt/bill_cnt dish_90001870_bill_rate,
        d_90001871_cnt/bill_cnt dish_90001871_bill_rate,
        d_90001872_cnt/bill_cnt dish_90001872_bill_rate,
        d_90001873_cnt/bill_cnt dish_90001873_bill_rate,
        d_90001874_cnt/bill_cnt dish_90001874_bill_rate,
        d_90001875_cnt/bill_cnt dish_90001875_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002014_cnt/bill_cnt dish_90002014_bill_rate,
        d_90002483_cnt/bill_cnt dish_90002483_bill_rate,
        d_90002484_cnt/bill_cnt dish_90002484_bill_rate,
        d_90002485_cnt/bill_cnt dish_90002485_bill_rate,
        d_90002486_cnt/bill_cnt dish_90002486_bill_rate,
        d_90002487_cnt/bill_cnt dish_90002487_bill_rate,
        d_90002488_cnt/bill_cnt dish_90002488_bill_rate,
        d_90002489_cnt/bill_cnt dish_90002489_bill_rate,
        d_90002492_cnt/bill_cnt dish_90002492_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003887_cnt/bill_cnt dish_90003887_bill_rate,
        d_90004278_cnt/bill_cnt dish_90004278_bill_rate,
        d_90004279_cnt/bill_cnt dish_90004279_bill_rate,
        d_90004280_cnt/bill_cnt dish_90004280_bill_rate,
        d_90004282_cnt/bill_cnt dish_90004282_bill_rate,
        d_90004286_cnt/bill_cnt dish_90004286_bill_rate,
        d_90004292_cnt/bill_cnt dish_90004292_bill_rate,
        d_90004293_cnt/bill_cnt dish_90004293_bill_rate,
        d_90004294_cnt/bill_cnt dish_90004294_bill_rate,
        d_90004338_cnt/bill_cnt dish_90004338_bill_rate,
        d_90004495_cnt/bill_cnt dish_90004495_bill_rate,
        d_90004496_cnt/bill_cnt dish_90004496_bill_rate,
        d_90004497_cnt/bill_cnt dish_90004497_bill_rate,
        d_90004499_cnt/bill_cnt dish_90004499_bill_rate,
        d_90004500_cnt/bill_cnt dish_90004500_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004508_cnt/bill_cnt dish_90004508_bill_rate,
        d_90004658_cnt/bill_cnt dish_90004658_bill_rate,
        d_90004659_cnt/bill_cnt dish_90004659_bill_rate,
        d_90004774_cnt/bill_cnt dish_90004774_bill_rate,
        d_90004777_cnt/bill_cnt dish_90004777_bill_rate,
        d_90004789_cnt/bill_cnt dish_90004789_bill_rate,
        d_90004790_cnt/bill_cnt dish_90004790_bill_rate,
        d_90004793_cnt/bill_cnt dish_90004793_bill_rate,
        d_90004795_cnt/bill_cnt dish_90004795_bill_rate,
        d_90004798_cnt/bill_cnt dish_90004798_bill_rate,
        d_90004875_cnt/bill_cnt dish_90004875_bill_rate,
        d_90005121_cnt/bill_cnt dish_90005121_bill_rate,
        d_90005386_cnt/bill_cnt dish_90005386_bill_rate,
        d_90005387_cnt/bill_cnt dish_90005387_bill_rate,
        d_90005456_cnt/bill_cnt dish_90005456_bill_rate,
        d_90005458_cnt/bill_cnt dish_90005458_bill_rate,
        d_90005462_cnt/bill_cnt dish_90005462_bill_rate,
        d_90005520_cnt/bill_cnt dish_90005520_bill_rate,
        d_90005523_cnt/bill_cnt dish_90005523_bill_rate,
        d_90005524_cnt/bill_cnt dish_90005524_bill_rate,
        d_90005528_cnt/bill_cnt dish_90005528_bill_rate,
        d_90005616_cnt/bill_cnt dish_90005616_bill_rate,
        d_90005821_cnt/bill_cnt dish_90005821_bill_rate,
        d_90005822_cnt/bill_cnt dish_90005822_bill_rate,
        d_90005823_cnt/bill_cnt dish_90005823_bill_rate,
        d_90005824_cnt/bill_cnt dish_90005824_bill_rate,
        d_90005877_cnt/bill_cnt dish_90005877_bill_rate,
        d_90005932_cnt/bill_cnt dish_90005932_bill_rate,
        d_90005971_cnt/bill_cnt dish_90005971_bill_rate,
        d_90006176_cnt/bill_cnt dish_90006176_bill_rate,
        d_90006368_cnt/bill_cnt dish_90006368_bill_rate,
        d_90006370_cnt/bill_cnt dish_90006370_bill_rate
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
'd_0', dish_09010206_bill_rate,
'd_1', dish_70001216_bill_rate,
'd_2', dish_90001418_bill_rate,
'd_3', dish_90001423_bill_rate,
'd_4', dish_90001866_bill_rate,
'd_5', dish_90001868_bill_rate,
'd_6', dish_90001870_bill_rate,
'd_7', dish_90001871_bill_rate,
'd_8', dish_90001872_bill_rate,
'd_9', dish_90001873_bill_rate,
'd_10', dish_90001874_bill_rate,
'd_11', dish_90001875_bill_rate,
'd_12', dish_90002013_bill_rate,
'd_13', dish_90002014_bill_rate,
'd_14', dish_90002483_bill_rate,
'd_15', dish_90002484_bill_rate,
'd_16', dish_90002485_bill_rate,
'd_17', dish_90002486_bill_rate,
'd_18', dish_90002487_bill_rate,
'd_19', dish_90002488_bill_rate,
'd_20', dish_90002489_bill_rate,
'd_21', dish_90002492_bill_rate,
'd_22', dish_90003886_bill_rate,
'd_23', dish_90003887_bill_rate,
'd_24', dish_90004278_bill_rate,
'd_25', dish_90004279_bill_rate,
'd_26', dish_90004280_bill_rate,
'd_27', dish_90004282_bill_rate,
'd_28', dish_90004286_bill_rate,
'd_29', dish_90004292_bill_rate,
'd_30', dish_90004293_bill_rate,
'd_31', dish_90004294_bill_rate,
'd_32', dish_90004338_bill_rate,
'd_33', dish_90004495_bill_rate,
'd_34', dish_90004496_bill_rate,
'd_35', dish_90004497_bill_rate,
'd_36', dish_90004499_bill_rate,
'd_37', dish_90004500_bill_rate,
'd_38', dish_90004507_bill_rate,
'd_39', dish_90004508_bill_rate,
'd_40', dish_90004658_bill_rate,
'd_41', dish_90004659_bill_rate,
'd_42', dish_90004774_bill_rate,
'd_43', dish_90004777_bill_rate,
'd_44', dish_90004789_bill_rate,
'd_45', dish_90004790_bill_rate,
'd_46', dish_90004793_bill_rate,
'd_47', dish_90004795_bill_rate,
'd_48', dish_90004798_bill_rate,
'd_49', dish_90004875_bill_rate,
'd_50', dish_90005121_bill_rate,
'd_51', dish_90005386_bill_rate,
'd_52', dish_90005387_bill_rate,
'd_53', dish_90005456_bill_rate,
'd_54', dish_90005458_bill_rate,
'd_55', dish_90005462_bill_rate,
'd_56', dish_90005520_bill_rate,
'd_57', dish_90005523_bill_rate,
'd_58', dish_90005524_bill_rate,
'd_59', dish_90005528_bill_rate,
'd_60', dish_90005616_bill_rate,
'd_61', dish_90005821_bill_rate,
'd_62', dish_90005822_bill_rate,
'd_63', dish_90005823_bill_rate,
'd_64', dish_90005824_bill_rate,
'd_65', dish_90005877_bill_rate,
'd_66', dish_90005932_bill_rate,
'd_67', dish_90005971_bill_rate,
'd_68', dish_90006176_bill_rate,
'd_69', dish_90006368_bill_rate,
'd_70', dish_90006370_bill_rate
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