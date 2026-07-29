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
----------------------------------------------- 3007 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3007, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3007'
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
        d_13020019_cnt/bill_cnt dish_13020019_bill_rate,
        d_13020032_cnt/bill_cnt dish_13020032_bill_rate,
        d_13020034_cnt/bill_cnt dish_13020034_bill_rate,
        d_13020038_cnt/bill_cnt dish_13020038_bill_rate,
        d_13020065_cnt/bill_cnt dish_13020065_bill_rate,
        d_13020133_cnt/bill_cnt dish_13020133_bill_rate,
        d_13020148_cnt/bill_cnt dish_13020148_bill_rate,
        d_13020219_cnt/bill_cnt dish_13020219_bill_rate,
        d_13020227_cnt/bill_cnt dish_13020227_bill_rate,
        d_13020269_cnt/bill_cnt dish_13020269_bill_rate,
        d_13020365_cnt/bill_cnt dish_13020365_bill_rate,
        d_13020366_cnt/bill_cnt dish_13020366_bill_rate,
        d_13020367_cnt/bill_cnt dish_13020367_bill_rate,
        d_13020384_cnt/bill_cnt dish_13020384_bill_rate,
        d_13020394_cnt/bill_cnt dish_13020394_bill_rate,
        d_13020396_cnt/bill_cnt dish_13020396_bill_rate,
        d_13020495_cnt/bill_cnt dish_13020495_bill_rate,
        d_13040001_cnt/bill_cnt dish_13040001_bill_rate,
        d_13040002_cnt/bill_cnt dish_13040002_bill_rate,
        d_13040003_cnt/bill_cnt dish_13040003_bill_rate,
        d_13040010_cnt/bill_cnt dish_13040010_bill_rate,
        d_13040017_cnt/bill_cnt dish_13040017_bill_rate,
        d_13040025_cnt/bill_cnt dish_13040025_bill_rate,
        d_13040033_cnt/bill_cnt dish_13040033_bill_rate,
        d_13040037_cnt/bill_cnt dish_13040037_bill_rate,
        d_13040060_cnt/bill_cnt dish_13040060_bill_rate,
        d_13040077_cnt/bill_cnt dish_13040077_bill_rate,
        d_13040105_cnt/bill_cnt dish_13040105_bill_rate,
        d_13040274_cnt/bill_cnt dish_13040274_bill_rate,
        d_13040284_cnt/bill_cnt dish_13040284_bill_rate,
        d_13040320_cnt/bill_cnt dish_13040320_bill_rate,
        d_13070002_cnt/bill_cnt dish_13070002_bill_rate,
        d_70000588_cnt/bill_cnt dish_70000588_bill_rate,
        d_70000621_cnt/bill_cnt dish_70000621_bill_rate,
        d_70000622_cnt/bill_cnt dish_70000622_bill_rate,
        d_70000719_cnt/bill_cnt dish_70000719_bill_rate,
        d_70000720_cnt/bill_cnt dish_70000720_bill_rate,
        d_70000745_cnt/bill_cnt dish_70000745_bill_rate,
        d_70000773_cnt/bill_cnt dish_70000773_bill_rate,
        d_70000776_cnt/bill_cnt dish_70000776_bill_rate,
        d_70000777_cnt/bill_cnt dish_70000777_bill_rate,
        d_70000824_cnt/bill_cnt dish_70000824_bill_rate,
        d_70000834_cnt/bill_cnt dish_70000834_bill_rate,
        d_70000954_cnt/bill_cnt dish_70000954_bill_rate,
        d_70000993_cnt/bill_cnt dish_70000993_bill_rate,
        d_70001180_cnt/bill_cnt dish_70001180_bill_rate,
        d_70001467_cnt/bill_cnt dish_70001467_bill_rate,
        d_70001796_cnt/bill_cnt dish_70001796_bill_rate,
        d_90000094_cnt/bill_cnt dish_90000094_bill_rate,
        d_90000795_cnt/bill_cnt dish_90000795_bill_rate,
        d_90000821_cnt/bill_cnt dish_90000821_bill_rate,
        d_90001296_cnt/bill_cnt dish_90001296_bill_rate,
        d_90001334_cnt/bill_cnt dish_90001334_bill_rate,
        d_90001438_cnt/bill_cnt dish_90001438_bill_rate,
        d_90001467_cnt/bill_cnt dish_90001467_bill_rate,
        d_90001481_cnt/bill_cnt dish_90001481_bill_rate,
        d_90001519_cnt/bill_cnt dish_90001519_bill_rate,
        d_90001521_cnt/bill_cnt dish_90001521_bill_rate,
        d_90001584_cnt/bill_cnt dish_90001584_bill_rate,
        d_90001639_cnt/bill_cnt dish_90001639_bill_rate,
        d_90001772_cnt/bill_cnt dish_90001772_bill_rate,
        d_90001956_cnt/bill_cnt dish_90001956_bill_rate,
        d_90002080_cnt/bill_cnt dish_90002080_bill_rate,
        d_90002228_cnt/bill_cnt dish_90002228_bill_rate,
        d_90002234_cnt/bill_cnt dish_90002234_bill_rate,
        d_90002298_cnt/bill_cnt dish_90002298_bill_rate,
        d_90003355_cnt/bill_cnt dish_90003355_bill_rate,
        d_90003389_cnt/bill_cnt dish_90003389_bill_rate,
        d_90004046_cnt/bill_cnt dish_90004046_bill_rate,
        d_90004208_cnt/bill_cnt dish_90004208_bill_rate,
        d_90004584_cnt/bill_cnt dish_90004584_bill_rate,
        d_90004615_cnt/bill_cnt dish_90004615_bill_rate,
        d_90004616_cnt/bill_cnt dish_90004616_bill_rate,
        d_90004681_cnt/bill_cnt dish_90004681_bill_rate,
        d_90004963_cnt/bill_cnt dish_90004963_bill_rate,
        d_90004965_cnt/bill_cnt dish_90004965_bill_rate,
        d_90004966_cnt/bill_cnt dish_90004966_bill_rate,
        d_90004967_cnt/bill_cnt dish_90004967_bill_rate,
        d_90004968_cnt/bill_cnt dish_90004968_bill_rate,
        d_90004969_cnt/bill_cnt dish_90004969_bill_rate,
        d_90004970_cnt/bill_cnt dish_90004970_bill_rate,
        d_90004971_cnt/bill_cnt dish_90004971_bill_rate,
        d_90004973_cnt/bill_cnt dish_90004973_bill_rate,
        d_90004974_cnt/bill_cnt dish_90004974_bill_rate,
        d_90005028_cnt/bill_cnt dish_90005028_bill_rate,
        d_90005032_cnt/bill_cnt dish_90005032_bill_rate,
        d_90005063_cnt/bill_cnt dish_90005063_bill_rate,
        d_90005071_cnt/bill_cnt dish_90005071_bill_rate,
        d_90005346_cnt/bill_cnt dish_90005346_bill_rate,
        d_90005350_cnt/bill_cnt dish_90005350_bill_rate,
        d_90005351_cnt/bill_cnt dish_90005351_bill_rate,
        d_90005359_cnt/bill_cnt dish_90005359_bill_rate,
        d_90005360_cnt/bill_cnt dish_90005360_bill_rate,
        d_90005361_cnt/bill_cnt dish_90005361_bill_rate,
        d_90005422_cnt/bill_cnt dish_90005422_bill_rate,
        d_90005424_cnt/bill_cnt dish_90005424_bill_rate,
        d_90005425_cnt/bill_cnt dish_90005425_bill_rate,
        d_90005589_cnt/bill_cnt dish_90005589_bill_rate,
        d_90005687_cnt/bill_cnt dish_90005687_bill_rate,
        d_90005958_cnt/bill_cnt dish_90005958_bill_rate,
        d_90006008_cnt/bill_cnt dish_90006008_bill_rate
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
'd_0', dish_13020019_bill_rate,
'd_1', dish_13020032_bill_rate,
'd_2', dish_13020034_bill_rate,
'd_3', dish_13020038_bill_rate,
'd_4', dish_13020065_bill_rate,
'd_5', dish_13020133_bill_rate,
'd_6', dish_13020148_bill_rate,
'd_7', dish_13020219_bill_rate,
'd_8', dish_13020227_bill_rate,
'd_9', dish_13020269_bill_rate,
'd_10', dish_13020365_bill_rate,
'd_11', dish_13020366_bill_rate,
'd_12', dish_13020367_bill_rate,
'd_13', dish_13020384_bill_rate,
'd_14', dish_13020394_bill_rate,
'd_15', dish_13020396_bill_rate,
'd_16', dish_13020495_bill_rate,
'd_17', dish_13040001_bill_rate,
'd_18', dish_13040002_bill_rate,
'd_19', dish_13040003_bill_rate,
'd_20', dish_13040010_bill_rate,
'd_21', dish_13040017_bill_rate,
'd_22', dish_13040025_bill_rate,
'd_23', dish_13040033_bill_rate,
'd_24', dish_13040037_bill_rate,
'd_25', dish_13040060_bill_rate,
'd_26', dish_13040077_bill_rate,
'd_27', dish_13040105_bill_rate,
'd_28', dish_13040274_bill_rate,
'd_29', dish_13040284_bill_rate,
'd_30', dish_13040320_bill_rate,
'd_31', dish_13070002_bill_rate,
'd_32', dish_70000588_bill_rate,
'd_33', dish_70000621_bill_rate,
'd_34', dish_70000622_bill_rate,
'd_35', dish_70000719_bill_rate,
'd_36', dish_70000720_bill_rate,
'd_37', dish_70000745_bill_rate,
'd_38', dish_70000773_bill_rate,
'd_39', dish_70000776_bill_rate,
'd_40', dish_70000777_bill_rate,
'd_41', dish_70000824_bill_rate,
'd_42', dish_70000834_bill_rate,
'd_43', dish_70000954_bill_rate,
'd_44', dish_70000993_bill_rate,
'd_45', dish_70001180_bill_rate,
'd_46', dish_70001467_bill_rate,
'd_47', dish_70001796_bill_rate,
'd_48', dish_90000094_bill_rate,
'd_49', dish_90000795_bill_rate,
'd_50', dish_90000821_bill_rate,
'd_51', dish_90001296_bill_rate,
'd_52', dish_90001334_bill_rate,
'd_53', dish_90001438_bill_rate,
'd_54', dish_90001467_bill_rate,
'd_55', dish_90001481_bill_rate,
'd_56', dish_90001519_bill_rate,
'd_57', dish_90001521_bill_rate,
'd_58', dish_90001584_bill_rate,
'd_59', dish_90001639_bill_rate,
'd_60', dish_90001772_bill_rate,
'd_61', dish_90001956_bill_rate,
'd_62', dish_90002080_bill_rate,
'd_63', dish_90002228_bill_rate,
'd_64', dish_90002234_bill_rate,
'd_65', dish_90002298_bill_rate,
'd_66', dish_90003355_bill_rate,
'd_67', dish_90003389_bill_rate,
'd_68', dish_90004046_bill_rate,
'd_69', dish_90004208_bill_rate,
'd_70', dish_90004584_bill_rate,
'd_71', dish_90004615_bill_rate,
'd_72', dish_90004616_bill_rate,
'd_73', dish_90004681_bill_rate,
'd_74', dish_90004963_bill_rate,
'd_75', dish_90004965_bill_rate,
'd_76', dish_90004966_bill_rate,
'd_77', dish_90004967_bill_rate,
'd_78', dish_90004968_bill_rate,
'd_79', dish_90004969_bill_rate,
'd_80', dish_90004970_bill_rate,
'd_81', dish_90004971_bill_rate,
'd_82', dish_90004973_bill_rate,
'd_83', dish_90004974_bill_rate,
'd_84', dish_90005028_bill_rate,
'd_85', dish_90005032_bill_rate,
'd_86', dish_90005063_bill_rate,
'd_87', dish_90005071_bill_rate,
'd_88', dish_90005346_bill_rate,
'd_89', dish_90005350_bill_rate,
'd_90', dish_90005351_bill_rate,
'd_91', dish_90005359_bill_rate,
'd_92', dish_90005360_bill_rate,
'd_93', dish_90005361_bill_rate,
'd_94', dish_90005422_bill_rate,
'd_95', dish_90005424_bill_rate,
'd_96', dish_90005425_bill_rate,
'd_97', dish_90005589_bill_rate,
'd_98', dish_90005687_bill_rate,
'd_99', dish_90005958_bill_rate,
'd_100', dish_90006008_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3007, data_type='candidate')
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
    SELECT b.mbr_id ,
        last_bill_dt,
        first_bill_dt,
        dish_cnt,
        bill_cnt,
        mbr_schedule_name_1_cnt,
        mbr_schedule_name_2_cnt,
        mbr_schedule_name_3_cnt,
        d_13020019_cnt/bill_cnt dish_13020019_bill_rate,
        d_13020032_cnt/bill_cnt dish_13020032_bill_rate,
        d_13020034_cnt/bill_cnt dish_13020034_bill_rate,
        d_13020038_cnt/bill_cnt dish_13020038_bill_rate,
        d_13020065_cnt/bill_cnt dish_13020065_bill_rate,
        d_13020133_cnt/bill_cnt dish_13020133_bill_rate,
        d_13020148_cnt/bill_cnt dish_13020148_bill_rate,
        d_13020219_cnt/bill_cnt dish_13020219_bill_rate,
        d_13020227_cnt/bill_cnt dish_13020227_bill_rate,
        d_13020269_cnt/bill_cnt dish_13020269_bill_rate,
        d_13020365_cnt/bill_cnt dish_13020365_bill_rate,
        d_13020366_cnt/bill_cnt dish_13020366_bill_rate,
        d_13020367_cnt/bill_cnt dish_13020367_bill_rate,
        d_13020384_cnt/bill_cnt dish_13020384_bill_rate,
        d_13020394_cnt/bill_cnt dish_13020394_bill_rate,
        d_13020396_cnt/bill_cnt dish_13020396_bill_rate,
        d_13020495_cnt/bill_cnt dish_13020495_bill_rate,
        d_13040001_cnt/bill_cnt dish_13040001_bill_rate,
        d_13040002_cnt/bill_cnt dish_13040002_bill_rate,
        d_13040003_cnt/bill_cnt dish_13040003_bill_rate,
        d_13040010_cnt/bill_cnt dish_13040010_bill_rate,
        d_13040017_cnt/bill_cnt dish_13040017_bill_rate,
        d_13040025_cnt/bill_cnt dish_13040025_bill_rate,
        d_13040033_cnt/bill_cnt dish_13040033_bill_rate,
        d_13040037_cnt/bill_cnt dish_13040037_bill_rate,
        d_13040060_cnt/bill_cnt dish_13040060_bill_rate,
        d_13040077_cnt/bill_cnt dish_13040077_bill_rate,
        d_13040105_cnt/bill_cnt dish_13040105_bill_rate,
        d_13040274_cnt/bill_cnt dish_13040274_bill_rate,
        d_13040284_cnt/bill_cnt dish_13040284_bill_rate,
        d_13040320_cnt/bill_cnt dish_13040320_bill_rate,
        d_13070002_cnt/bill_cnt dish_13070002_bill_rate,
        d_70000588_cnt/bill_cnt dish_70000588_bill_rate,
        d_70000621_cnt/bill_cnt dish_70000621_bill_rate,
        d_70000622_cnt/bill_cnt dish_70000622_bill_rate,
        d_70000719_cnt/bill_cnt dish_70000719_bill_rate,
        d_70000720_cnt/bill_cnt dish_70000720_bill_rate,
        d_70000745_cnt/bill_cnt dish_70000745_bill_rate,
        d_70000773_cnt/bill_cnt dish_70000773_bill_rate,
        d_70000776_cnt/bill_cnt dish_70000776_bill_rate,
        d_70000777_cnt/bill_cnt dish_70000777_bill_rate,
        d_70000824_cnt/bill_cnt dish_70000824_bill_rate,
        d_70000834_cnt/bill_cnt dish_70000834_bill_rate,
        d_70000954_cnt/bill_cnt dish_70000954_bill_rate,
        d_70000993_cnt/bill_cnt dish_70000993_bill_rate,
        d_70001180_cnt/bill_cnt dish_70001180_bill_rate,
        d_70001467_cnt/bill_cnt dish_70001467_bill_rate,
        d_70001796_cnt/bill_cnt dish_70001796_bill_rate,
        d_90000094_cnt/bill_cnt dish_90000094_bill_rate,
        d_90000795_cnt/bill_cnt dish_90000795_bill_rate,
        d_90000821_cnt/bill_cnt dish_90000821_bill_rate,
        d_90001296_cnt/bill_cnt dish_90001296_bill_rate,
        d_90001334_cnt/bill_cnt dish_90001334_bill_rate,
        d_90001438_cnt/bill_cnt dish_90001438_bill_rate,
        d_90001467_cnt/bill_cnt dish_90001467_bill_rate,
        d_90001481_cnt/bill_cnt dish_90001481_bill_rate,
        d_90001519_cnt/bill_cnt dish_90001519_bill_rate,
        d_90001521_cnt/bill_cnt dish_90001521_bill_rate,
        d_90001584_cnt/bill_cnt dish_90001584_bill_rate,
        d_90001639_cnt/bill_cnt dish_90001639_bill_rate,
        d_90001772_cnt/bill_cnt dish_90001772_bill_rate,
        d_90001956_cnt/bill_cnt dish_90001956_bill_rate,
        d_90002080_cnt/bill_cnt dish_90002080_bill_rate,
        d_90002228_cnt/bill_cnt dish_90002228_bill_rate,
        d_90002234_cnt/bill_cnt dish_90002234_bill_rate,
        d_90002298_cnt/bill_cnt dish_90002298_bill_rate,
        d_90003355_cnt/bill_cnt dish_90003355_bill_rate,
        d_90003389_cnt/bill_cnt dish_90003389_bill_rate,
        d_90004046_cnt/bill_cnt dish_90004046_bill_rate,
        d_90004208_cnt/bill_cnt dish_90004208_bill_rate,
        d_90004584_cnt/bill_cnt dish_90004584_bill_rate,
        d_90004615_cnt/bill_cnt dish_90004615_bill_rate,
        d_90004616_cnt/bill_cnt dish_90004616_bill_rate,
        d_90004681_cnt/bill_cnt dish_90004681_bill_rate,
        d_90004963_cnt/bill_cnt dish_90004963_bill_rate,
        d_90004965_cnt/bill_cnt dish_90004965_bill_rate,
        d_90004966_cnt/bill_cnt dish_90004966_bill_rate,
        d_90004967_cnt/bill_cnt dish_90004967_bill_rate,
        d_90004968_cnt/bill_cnt dish_90004968_bill_rate,
        d_90004969_cnt/bill_cnt dish_90004969_bill_rate,
        d_90004970_cnt/bill_cnt dish_90004970_bill_rate,
        d_90004971_cnt/bill_cnt dish_90004971_bill_rate,
        d_90004973_cnt/bill_cnt dish_90004973_bill_rate,
        d_90004974_cnt/bill_cnt dish_90004974_bill_rate,
        d_90005028_cnt/bill_cnt dish_90005028_bill_rate,
        d_90005032_cnt/bill_cnt dish_90005032_bill_rate,
        d_90005063_cnt/bill_cnt dish_90005063_bill_rate,
        d_90005071_cnt/bill_cnt dish_90005071_bill_rate,
        d_90005346_cnt/bill_cnt dish_90005346_bill_rate,
        d_90005350_cnt/bill_cnt dish_90005350_bill_rate,
        d_90005351_cnt/bill_cnt dish_90005351_bill_rate,
        d_90005359_cnt/bill_cnt dish_90005359_bill_rate,
        d_90005360_cnt/bill_cnt dish_90005360_bill_rate,
        d_90005361_cnt/bill_cnt dish_90005361_bill_rate,
        d_90005422_cnt/bill_cnt dish_90005422_bill_rate,
        d_90005424_cnt/bill_cnt dish_90005424_bill_rate,
        d_90005425_cnt/bill_cnt dish_90005425_bill_rate,
        d_90005589_cnt/bill_cnt dish_90005589_bill_rate,
        d_90005687_cnt/bill_cnt dish_90005687_bill_rate,
        d_90005958_cnt/bill_cnt dish_90005958_bill_rate,
        d_90006008_cnt/bill_cnt dish_90006008_bill_rate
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
'd_0', dish_13020019_bill_rate,
'd_1', dish_13020032_bill_rate,
'd_2', dish_13020034_bill_rate,
'd_3', dish_13020038_bill_rate,
'd_4', dish_13020065_bill_rate,
'd_5', dish_13020133_bill_rate,
'd_6', dish_13020148_bill_rate,
'd_7', dish_13020219_bill_rate,
'd_8', dish_13020227_bill_rate,
'd_9', dish_13020269_bill_rate,
'd_10', dish_13020365_bill_rate,
'd_11', dish_13020366_bill_rate,
'd_12', dish_13020367_bill_rate,
'd_13', dish_13020384_bill_rate,
'd_14', dish_13020394_bill_rate,
'd_15', dish_13020396_bill_rate,
'd_16', dish_13020495_bill_rate,
'd_17', dish_13040001_bill_rate,
'd_18', dish_13040002_bill_rate,
'd_19', dish_13040003_bill_rate,
'd_20', dish_13040010_bill_rate,
'd_21', dish_13040017_bill_rate,
'd_22', dish_13040025_bill_rate,
'd_23', dish_13040033_bill_rate,
'd_24', dish_13040037_bill_rate,
'd_25', dish_13040060_bill_rate,
'd_26', dish_13040077_bill_rate,
'd_27', dish_13040105_bill_rate,
'd_28', dish_13040274_bill_rate,
'd_29', dish_13040284_bill_rate,
'd_30', dish_13040320_bill_rate,
'd_31', dish_13070002_bill_rate,
'd_32', dish_70000588_bill_rate,
'd_33', dish_70000621_bill_rate,
'd_34', dish_70000622_bill_rate,
'd_35', dish_70000719_bill_rate,
'd_36', dish_70000720_bill_rate,
'd_37', dish_70000745_bill_rate,
'd_38', dish_70000773_bill_rate,
'd_39', dish_70000776_bill_rate,
'd_40', dish_70000777_bill_rate,
'd_41', dish_70000824_bill_rate,
'd_42', dish_70000834_bill_rate,
'd_43', dish_70000954_bill_rate,
'd_44', dish_70000993_bill_rate,
'd_45', dish_70001180_bill_rate,
'd_46', dish_70001467_bill_rate,
'd_47', dish_70001796_bill_rate,
'd_48', dish_90000094_bill_rate,
'd_49', dish_90000795_bill_rate,
'd_50', dish_90000821_bill_rate,
'd_51', dish_90001296_bill_rate,
'd_52', dish_90001334_bill_rate,
'd_53', dish_90001438_bill_rate,
'd_54', dish_90001467_bill_rate,
'd_55', dish_90001481_bill_rate,
'd_56', dish_90001519_bill_rate,
'd_57', dish_90001521_bill_rate,
'd_58', dish_90001584_bill_rate,
'd_59', dish_90001639_bill_rate,
'd_60', dish_90001772_bill_rate,
'd_61', dish_90001956_bill_rate,
'd_62', dish_90002080_bill_rate,
'd_63', dish_90002228_bill_rate,
'd_64', dish_90002234_bill_rate,
'd_65', dish_90002298_bill_rate,
'd_66', dish_90003355_bill_rate,
'd_67', dish_90003389_bill_rate,
'd_68', dish_90004046_bill_rate,
'd_69', dish_90004208_bill_rate,
'd_70', dish_90004584_bill_rate,
'd_71', dish_90004615_bill_rate,
'd_72', dish_90004616_bill_rate,
'd_73', dish_90004681_bill_rate,
'd_74', dish_90004963_bill_rate,
'd_75', dish_90004965_bill_rate,
'd_76', dish_90004966_bill_rate,
'd_77', dish_90004967_bill_rate,
'd_78', dish_90004968_bill_rate,
'd_79', dish_90004969_bill_rate,
'd_80', dish_90004970_bill_rate,
'd_81', dish_90004971_bill_rate,
'd_82', dish_90004973_bill_rate,
'd_83', dish_90004974_bill_rate,
'd_84', dish_90005028_bill_rate,
'd_85', dish_90005032_bill_rate,
'd_86', dish_90005063_bill_rate,
'd_87', dish_90005071_bill_rate,
'd_88', dish_90005346_bill_rate,
'd_89', dish_90005350_bill_rate,
'd_90', dish_90005351_bill_rate,
'd_91', dish_90005359_bill_rate,
'd_92', dish_90005360_bill_rate,
'd_93', dish_90005361_bill_rate,
'd_94', dish_90005422_bill_rate,
'd_95', dish_90005424_bill_rate,
'd_96', dish_90005425_bill_rate,
'd_97', dish_90005589_bill_rate,
'd_98', dish_90005687_bill_rate,
'd_99', dish_90005958_bill_rate,
'd_100', dish_90006008_bill_rate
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