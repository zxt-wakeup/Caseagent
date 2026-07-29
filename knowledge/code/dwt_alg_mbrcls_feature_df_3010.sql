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
----------------------------------------------- 3010 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3010, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3010'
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
        
        d_03010021_cnt/bill_cnt dish_03010021_bill_rate,
        d_09010311_cnt/bill_cnt dish_09010311_bill_rate,
        d_09040119_cnt/bill_cnt dish_09040119_bill_rate,
        d_09040432_cnt/bill_cnt dish_09040432_bill_rate,
        d_10020021_cnt/bill_cnt dish_10020021_bill_rate,
        d_10020025_cnt/bill_cnt dish_10020025_bill_rate,
        d_10020027_cnt/bill_cnt dish_10020027_bill_rate,
        d_10020029_cnt/bill_cnt dish_10020029_bill_rate,
        d_10020031_cnt/bill_cnt dish_10020031_bill_rate,
        d_10020041_cnt/bill_cnt dish_10020041_bill_rate,
        d_10020049_cnt/bill_cnt dish_10020049_bill_rate,
        d_10020051_cnt/bill_cnt dish_10020051_bill_rate,
        d_10020053_cnt/bill_cnt dish_10020053_bill_rate,
        d_10020061_cnt/bill_cnt dish_10020061_bill_rate,
        d_10020063_cnt/bill_cnt dish_10020063_bill_rate,
        d_10020065_cnt/bill_cnt dish_10020065_bill_rate,
        d_10020067_cnt/bill_cnt dish_10020067_bill_rate,
        d_10020069_cnt/bill_cnt dish_10020069_bill_rate,
        d_10020071_cnt/bill_cnt dish_10020071_bill_rate,
        d_10020073_cnt/bill_cnt dish_10020073_bill_rate,
        d_10020075_cnt/bill_cnt dish_10020075_bill_rate,
        d_10020087_cnt/bill_cnt dish_10020087_bill_rate,
        d_10020095_cnt/bill_cnt dish_10020095_bill_rate,
        d_10020115_cnt/bill_cnt dish_10020115_bill_rate,
        d_10020140_cnt/bill_cnt dish_10020140_bill_rate,
        d_10020154_cnt/bill_cnt dish_10020154_bill_rate,
        d_10020160_cnt/bill_cnt dish_10020160_bill_rate,
        d_10020162_cnt/bill_cnt dish_10020162_bill_rate,
        d_10020175_cnt/bill_cnt dish_10020175_bill_rate,
        d_10020214_cnt/bill_cnt dish_10020214_bill_rate,
        d_10020456_cnt/bill_cnt dish_10020456_bill_rate,
        d_10020524_cnt/bill_cnt dish_10020524_bill_rate,
        d_10020560_cnt/bill_cnt dish_10020560_bill_rate,
        d_10020608_cnt/bill_cnt dish_10020608_bill_rate,
        d_10020611_cnt/bill_cnt dish_10020611_bill_rate,
        d_10030056_cnt/bill_cnt dish_10030056_bill_rate,
        d_10030101_cnt/bill_cnt dish_10030101_bill_rate,
        d_10030155_cnt/bill_cnt dish_10030155_bill_rate,
        d_10030193_cnt/bill_cnt dish_10030193_bill_rate,
        d_10030280_cnt/bill_cnt dish_10030280_bill_rate,
        d_10030292_cnt/bill_cnt dish_10030292_bill_rate,
        d_10030298_cnt/bill_cnt dish_10030298_bill_rate,
        d_10030307_cnt/bill_cnt dish_10030307_bill_rate,
        d_10030328_cnt/bill_cnt dish_10030328_bill_rate,
        d_10030335_cnt/bill_cnt dish_10030335_bill_rate,
        d_10140009_cnt/bill_cnt dish_10140009_bill_rate,
        d_14040039_cnt/bill_cnt dish_14040039_bill_rate,
        d_70000778_cnt/bill_cnt dish_70000778_bill_rate,
        d_70000950_cnt/bill_cnt dish_70000950_bill_rate,
        d_70001063_cnt/bill_cnt dish_70001063_bill_rate,
        d_70001171_cnt/bill_cnt dish_70001171_bill_rate,
        d_70002233_cnt/bill_cnt dish_70002233_bill_rate,
        d_70002566_cnt/bill_cnt dish_70002566_bill_rate,
        d_70002873_cnt/bill_cnt dish_70002873_bill_rate,
        d_90000100_cnt/bill_cnt dish_90000100_bill_rate,
        d_90000124_cnt/bill_cnt dish_90000124_bill_rate,
        d_90000430_cnt/bill_cnt dish_90000430_bill_rate,
        d_90002085_cnt/bill_cnt dish_90002085_bill_rate,
        d_90002246_cnt/bill_cnt dish_90002246_bill_rate,
        d_90002717_cnt/bill_cnt dish_90002717_bill_rate,
        d_90003120_cnt/bill_cnt dish_90003120_bill_rate,
        d_90003236_cnt/bill_cnt dish_90003236_bill_rate,
        d_90003351_cnt/bill_cnt dish_90003351_bill_rate,
        d_90003419_cnt/bill_cnt dish_90003419_bill_rate,
        d_90003508_cnt/bill_cnt dish_90003508_bill_rate,
        d_90003693_cnt/bill_cnt dish_90003693_bill_rate,
        d_90003940_cnt/bill_cnt dish_90003940_bill_rate,
        d_90004052_cnt/bill_cnt dish_90004052_bill_rate,
        d_90004087_cnt/bill_cnt dish_90004087_bill_rate,
        d_90004235_cnt/bill_cnt dish_90004235_bill_rate,
        d_90004258_cnt/bill_cnt dish_90004258_bill_rate,
        d_90004334_cnt/bill_cnt dish_90004334_bill_rate,
        d_90004337_cnt/bill_cnt dish_90004337_bill_rate,
        d_90004802_cnt/bill_cnt dish_90004802_bill_rate,
        d_90005002_cnt/bill_cnt dish_90005002_bill_rate,
        d_90005003_cnt/bill_cnt dish_90005003_bill_rate,
        d_90005134_cnt/bill_cnt dish_90005134_bill_rate,
        d_90005150_cnt/bill_cnt dish_90005150_bill_rate,
        d_90005151_cnt/bill_cnt dish_90005151_bill_rate,
        d_90005153_cnt/bill_cnt dish_90005153_bill_rate,
        d_90005154_cnt/bill_cnt dish_90005154_bill_rate,
        d_90005155_cnt/bill_cnt dish_90005155_bill_rate,
        d_90005338_cnt/bill_cnt dish_90005338_bill_rate,
        d_90005339_cnt/bill_cnt dish_90005339_bill_rate,
        d_90005384_cnt/bill_cnt dish_90005384_bill_rate,
        d_90005446_cnt/bill_cnt dish_90005446_bill_rate,
        d_90005518_cnt/bill_cnt dish_90005518_bill_rate,
        d_90005581_cnt/bill_cnt dish_90005581_bill_rate,
        d_90005582_cnt/bill_cnt dish_90005582_bill_rate,
        d_90005634_cnt/bill_cnt dish_90005634_bill_rate,
        d_90005663_cnt/bill_cnt dish_90005663_bill_rate,
        d_90005697_cnt/bill_cnt dish_90005697_bill_rate,
        d_90005698_cnt/bill_cnt dish_90005698_bill_rate,
        d_90005808_cnt/bill_cnt dish_90005808_bill_rate,
        d_90006036_cnt/bill_cnt dish_90006036_bill_rate,
        d_90006038_cnt/bill_cnt dish_90006038_bill_rate,
        d_90006040_cnt/bill_cnt dish_90006040_bill_rate,
        d_90006098_cnt/bill_cnt dish_90006098_bill_rate,
        d_90006102_cnt/bill_cnt dish_90006102_bill_rate,
        d_90006103_cnt/bill_cnt dish_90006103_bill_rate,
        d_90006104_cnt/bill_cnt dish_90006104_bill_rate,
        d_90006105_cnt/bill_cnt dish_90006105_bill_rate,
        d_90006106_cnt/bill_cnt dish_90006106_bill_rate,
        d_90006107_cnt/bill_cnt dish_90006107_bill_rate,
        d_90006108_cnt/bill_cnt dish_90006108_bill_rate,
        d_90006109_cnt/bill_cnt dish_90006109_bill_rate,
        d_90006110_cnt/bill_cnt dish_90006110_bill_rate,
        d_90006177_cnt/bill_cnt dish_90006177_bill_rate,
        d_90006250_cnt/bill_cnt dish_90006250_bill_rate,
        d_90006266_cnt/bill_cnt dish_90006266_bill_rate,
        d_90006421_cnt/bill_cnt dish_90006421_bill_rate,
        d_90006436_cnt/bill_cnt dish_90006436_bill_rate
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
'd_0', dish_03010021_bill_rate,
'd_1', dish_09010311_bill_rate,
'd_2', dish_09040119_bill_rate,
'd_3', dish_09040432_bill_rate,
'd_4', dish_10020021_bill_rate,
'd_5', dish_10020025_bill_rate,
'd_6', dish_10020027_bill_rate,
'd_7', dish_10020029_bill_rate,
'd_8', dish_10020031_bill_rate,
'd_9', dish_10020041_bill_rate,
'd_10', dish_10020049_bill_rate,
'd_11', dish_10020051_bill_rate,
'd_12', dish_10020053_bill_rate,
'd_13', dish_10020061_bill_rate,
'd_14', dish_10020063_bill_rate,
'd_15', dish_10020065_bill_rate,
'd_16', dish_10020067_bill_rate,
'd_17', dish_10020069_bill_rate,
'd_18', dish_10020071_bill_rate,
'd_19', dish_10020073_bill_rate,
'd_20', dish_10020075_bill_rate,
'd_21', dish_10020087_bill_rate,
'd_22', dish_10020095_bill_rate,
'd_23', dish_10020115_bill_rate,
'd_24', dish_10020140_bill_rate,
'd_25', dish_10020154_bill_rate,
'd_26', dish_10020160_bill_rate,
'd_27', dish_10020162_bill_rate,
'd_28', dish_10020175_bill_rate,
'd_29', dish_10020214_bill_rate,
'd_30', dish_10020456_bill_rate,
'd_31', dish_10020524_bill_rate,
'd_32', dish_10020560_bill_rate,
'd_33', dish_10020608_bill_rate,
'd_34', dish_10020611_bill_rate,
'd_35', dish_10030056_bill_rate,
'd_36', dish_10030101_bill_rate,
'd_37', dish_10030155_bill_rate,
'd_38', dish_10030193_bill_rate,
'd_39', dish_10030280_bill_rate,
'd_40', dish_10030292_bill_rate,
'd_41', dish_10030298_bill_rate,
'd_42', dish_10030307_bill_rate,
'd_43', dish_10030328_bill_rate,
'd_44', dish_10030335_bill_rate,
'd_45', dish_10140009_bill_rate,
'd_46', dish_14040039_bill_rate,
'd_47', dish_70000778_bill_rate,
'd_48', dish_70000950_bill_rate,
'd_49', dish_70001063_bill_rate,
'd_50', dish_70001171_bill_rate,
'd_51', dish_70002233_bill_rate,
'd_52', dish_70002566_bill_rate,
'd_53', dish_70002873_bill_rate,
'd_54', dish_90000100_bill_rate,
'd_55', dish_90000124_bill_rate,
'd_56', dish_90000430_bill_rate,
'd_57', dish_90002085_bill_rate,
'd_58', dish_90002246_bill_rate,
'd_59', dish_90002717_bill_rate,
'd_60', dish_90003120_bill_rate,
'd_61', dish_90003236_bill_rate,
'd_62', dish_90003351_bill_rate,
'd_63', dish_90003419_bill_rate,
'd_64', dish_90003508_bill_rate,
'd_65', dish_90003693_bill_rate,
'd_66', dish_90003940_bill_rate,
'd_67', dish_90004052_bill_rate,
'd_68', dish_90004087_bill_rate,
'd_69', dish_90004235_bill_rate,
'd_70', dish_90004258_bill_rate,
'd_71', dish_90004334_bill_rate,
'd_72', dish_90004337_bill_rate,
'd_73', dish_90004802_bill_rate,
'd_74', dish_90005002_bill_rate,
'd_75', dish_90005003_bill_rate,
'd_76', dish_90005134_bill_rate,
'd_77', dish_90005150_bill_rate,
'd_78', dish_90005151_bill_rate,
'd_79', dish_90005153_bill_rate,
'd_80', dish_90005154_bill_rate,
'd_81', dish_90005155_bill_rate,
'd_82', dish_90005338_bill_rate,
'd_83', dish_90005339_bill_rate,
'd_84', dish_90005384_bill_rate,
'd_85', dish_90005446_bill_rate,
'd_86', dish_90005518_bill_rate,
'd_87', dish_90005581_bill_rate,
'd_88', dish_90005582_bill_rate,
'd_89', dish_90005634_bill_rate,
'd_90', dish_90005663_bill_rate,
'd_91', dish_90005697_bill_rate,
'd_92', dish_90005698_bill_rate,
'd_93', dish_90005808_bill_rate,
'd_94', dish_90006036_bill_rate,
'd_95', dish_90006038_bill_rate,
'd_96', dish_90006040_bill_rate,
'd_97', dish_90006098_bill_rate,
'd_98', dish_90006102_bill_rate,
'd_99', dish_90006103_bill_rate,
'd_100', dish_90006104_bill_rate,
'd_101', dish_90006105_bill_rate,
'd_102', dish_90006106_bill_rate,
'd_103', dish_90006107_bill_rate,
'd_104', dish_90006108_bill_rate,
'd_105', dish_90006109_bill_rate,
'd_106', dish_90006110_bill_rate,
'd_107', dish_90006177_bill_rate,
'd_108', dish_90006250_bill_rate,
'd_109', dish_90006266_bill_rate,
'd_110', dish_90006421_bill_rate,
'd_111', dish_90006436_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3010, data_type='candidate')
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
        
        d_03010021_cnt/bill_cnt dish_03010021_bill_rate,
        d_09010311_cnt/bill_cnt dish_09010311_bill_rate,
        d_09040119_cnt/bill_cnt dish_09040119_bill_rate,
        d_09040432_cnt/bill_cnt dish_09040432_bill_rate,
        d_10020021_cnt/bill_cnt dish_10020021_bill_rate,
        d_10020025_cnt/bill_cnt dish_10020025_bill_rate,
        d_10020027_cnt/bill_cnt dish_10020027_bill_rate,
        d_10020029_cnt/bill_cnt dish_10020029_bill_rate,
        d_10020031_cnt/bill_cnt dish_10020031_bill_rate,
        d_10020041_cnt/bill_cnt dish_10020041_bill_rate,
        d_10020049_cnt/bill_cnt dish_10020049_bill_rate,
        d_10020051_cnt/bill_cnt dish_10020051_bill_rate,
        d_10020053_cnt/bill_cnt dish_10020053_bill_rate,
        d_10020061_cnt/bill_cnt dish_10020061_bill_rate,
        d_10020063_cnt/bill_cnt dish_10020063_bill_rate,
        d_10020065_cnt/bill_cnt dish_10020065_bill_rate,
        d_10020067_cnt/bill_cnt dish_10020067_bill_rate,
        d_10020069_cnt/bill_cnt dish_10020069_bill_rate,
        d_10020071_cnt/bill_cnt dish_10020071_bill_rate,
        d_10020073_cnt/bill_cnt dish_10020073_bill_rate,
        d_10020075_cnt/bill_cnt dish_10020075_bill_rate,
        d_10020087_cnt/bill_cnt dish_10020087_bill_rate,
        d_10020095_cnt/bill_cnt dish_10020095_bill_rate,
        d_10020115_cnt/bill_cnt dish_10020115_bill_rate,
        d_10020140_cnt/bill_cnt dish_10020140_bill_rate,
        d_10020154_cnt/bill_cnt dish_10020154_bill_rate,
        d_10020160_cnt/bill_cnt dish_10020160_bill_rate,
        d_10020162_cnt/bill_cnt dish_10020162_bill_rate,
        d_10020175_cnt/bill_cnt dish_10020175_bill_rate,
        d_10020214_cnt/bill_cnt dish_10020214_bill_rate,
        d_10020456_cnt/bill_cnt dish_10020456_bill_rate,
        d_10020524_cnt/bill_cnt dish_10020524_bill_rate,
        d_10020560_cnt/bill_cnt dish_10020560_bill_rate,
        d_10020608_cnt/bill_cnt dish_10020608_bill_rate,
        d_10020611_cnt/bill_cnt dish_10020611_bill_rate,
        d_10030056_cnt/bill_cnt dish_10030056_bill_rate,
        d_10030101_cnt/bill_cnt dish_10030101_bill_rate,
        d_10030155_cnt/bill_cnt dish_10030155_bill_rate,
        d_10030193_cnt/bill_cnt dish_10030193_bill_rate,
        d_10030280_cnt/bill_cnt dish_10030280_bill_rate,
        d_10030292_cnt/bill_cnt dish_10030292_bill_rate,
        d_10030298_cnt/bill_cnt dish_10030298_bill_rate,
        d_10030307_cnt/bill_cnt dish_10030307_bill_rate,
        d_10030328_cnt/bill_cnt dish_10030328_bill_rate,
        d_10030335_cnt/bill_cnt dish_10030335_bill_rate,
        d_10140009_cnt/bill_cnt dish_10140009_bill_rate,
        d_14040039_cnt/bill_cnt dish_14040039_bill_rate,
        d_70000778_cnt/bill_cnt dish_70000778_bill_rate,
        d_70000950_cnt/bill_cnt dish_70000950_bill_rate,
        d_70001063_cnt/bill_cnt dish_70001063_bill_rate,
        d_70001171_cnt/bill_cnt dish_70001171_bill_rate,
        d_70002233_cnt/bill_cnt dish_70002233_bill_rate,
        d_70002566_cnt/bill_cnt dish_70002566_bill_rate,
        d_70002873_cnt/bill_cnt dish_70002873_bill_rate,
        d_90000100_cnt/bill_cnt dish_90000100_bill_rate,
        d_90000124_cnt/bill_cnt dish_90000124_bill_rate,
        d_90000430_cnt/bill_cnt dish_90000430_bill_rate,
        d_90002085_cnt/bill_cnt dish_90002085_bill_rate,
        d_90002246_cnt/bill_cnt dish_90002246_bill_rate,
        d_90002717_cnt/bill_cnt dish_90002717_bill_rate,
        d_90003120_cnt/bill_cnt dish_90003120_bill_rate,
        d_90003236_cnt/bill_cnt dish_90003236_bill_rate,
        d_90003351_cnt/bill_cnt dish_90003351_bill_rate,
        d_90003419_cnt/bill_cnt dish_90003419_bill_rate,
        d_90003508_cnt/bill_cnt dish_90003508_bill_rate,
        d_90003693_cnt/bill_cnt dish_90003693_bill_rate,
        d_90003940_cnt/bill_cnt dish_90003940_bill_rate,
        d_90004052_cnt/bill_cnt dish_90004052_bill_rate,
        d_90004087_cnt/bill_cnt dish_90004087_bill_rate,
        d_90004235_cnt/bill_cnt dish_90004235_bill_rate,
        d_90004258_cnt/bill_cnt dish_90004258_bill_rate,
        d_90004334_cnt/bill_cnt dish_90004334_bill_rate,
        d_90004337_cnt/bill_cnt dish_90004337_bill_rate,
        d_90004802_cnt/bill_cnt dish_90004802_bill_rate,
        d_90005002_cnt/bill_cnt dish_90005002_bill_rate,
        d_90005003_cnt/bill_cnt dish_90005003_bill_rate,
        d_90005134_cnt/bill_cnt dish_90005134_bill_rate,
        d_90005150_cnt/bill_cnt dish_90005150_bill_rate,
        d_90005151_cnt/bill_cnt dish_90005151_bill_rate,
        d_90005153_cnt/bill_cnt dish_90005153_bill_rate,
        d_90005154_cnt/bill_cnt dish_90005154_bill_rate,
        d_90005155_cnt/bill_cnt dish_90005155_bill_rate,
        d_90005338_cnt/bill_cnt dish_90005338_bill_rate,
        d_90005339_cnt/bill_cnt dish_90005339_bill_rate,
        d_90005384_cnt/bill_cnt dish_90005384_bill_rate,
        d_90005446_cnt/bill_cnt dish_90005446_bill_rate,
        d_90005518_cnt/bill_cnt dish_90005518_bill_rate,
        d_90005581_cnt/bill_cnt dish_90005581_bill_rate,
        d_90005582_cnt/bill_cnt dish_90005582_bill_rate,
        d_90005634_cnt/bill_cnt dish_90005634_bill_rate,
        d_90005663_cnt/bill_cnt dish_90005663_bill_rate,
        d_90005697_cnt/bill_cnt dish_90005697_bill_rate,
        d_90005698_cnt/bill_cnt dish_90005698_bill_rate,
        d_90005808_cnt/bill_cnt dish_90005808_bill_rate,
        d_90006036_cnt/bill_cnt dish_90006036_bill_rate,
        d_90006038_cnt/bill_cnt dish_90006038_bill_rate,
        d_90006040_cnt/bill_cnt dish_90006040_bill_rate,
        d_90006098_cnt/bill_cnt dish_90006098_bill_rate,
        d_90006102_cnt/bill_cnt dish_90006102_bill_rate,
        d_90006103_cnt/bill_cnt dish_90006103_bill_rate,
        d_90006104_cnt/bill_cnt dish_90006104_bill_rate,
        d_90006105_cnt/bill_cnt dish_90006105_bill_rate,
        d_90006106_cnt/bill_cnt dish_90006106_bill_rate,
        d_90006107_cnt/bill_cnt dish_90006107_bill_rate,
        d_90006108_cnt/bill_cnt dish_90006108_bill_rate,
        d_90006109_cnt/bill_cnt dish_90006109_bill_rate,
        d_90006110_cnt/bill_cnt dish_90006110_bill_rate,
        d_90006177_cnt/bill_cnt dish_90006177_bill_rate,
        d_90006250_cnt/bill_cnt dish_90006250_bill_rate,
        d_90006266_cnt/bill_cnt dish_90006266_bill_rate,
        d_90006421_cnt/bill_cnt dish_90006421_bill_rate,
        d_90006436_cnt/bill_cnt dish_90006436_bill_rate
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
'd_0', dish_03010021_bill_rate,
'd_1', dish_09010311_bill_rate,
'd_2', dish_09040119_bill_rate,
'd_3', dish_09040432_bill_rate,
'd_4', dish_10020021_bill_rate,
'd_5', dish_10020025_bill_rate,
'd_6', dish_10020027_bill_rate,
'd_7', dish_10020029_bill_rate,
'd_8', dish_10020031_bill_rate,
'd_9', dish_10020041_bill_rate,
'd_10', dish_10020049_bill_rate,
'd_11', dish_10020051_bill_rate,
'd_12', dish_10020053_bill_rate,
'd_13', dish_10020061_bill_rate,
'd_14', dish_10020063_bill_rate,
'd_15', dish_10020065_bill_rate,
'd_16', dish_10020067_bill_rate,
'd_17', dish_10020069_bill_rate,
'd_18', dish_10020071_bill_rate,
'd_19', dish_10020073_bill_rate,
'd_20', dish_10020075_bill_rate,
'd_21', dish_10020087_bill_rate,
'd_22', dish_10020095_bill_rate,
'd_23', dish_10020115_bill_rate,
'd_24', dish_10020140_bill_rate,
'd_25', dish_10020154_bill_rate,
'd_26', dish_10020160_bill_rate,
'd_27', dish_10020162_bill_rate,
'd_28', dish_10020175_bill_rate,
'd_29', dish_10020214_bill_rate,
'd_30', dish_10020456_bill_rate,
'd_31', dish_10020524_bill_rate,
'd_32', dish_10020560_bill_rate,
'd_33', dish_10020608_bill_rate,
'd_34', dish_10020611_bill_rate,
'd_35', dish_10030056_bill_rate,
'd_36', dish_10030101_bill_rate,
'd_37', dish_10030155_bill_rate,
'd_38', dish_10030193_bill_rate,
'd_39', dish_10030280_bill_rate,
'd_40', dish_10030292_bill_rate,
'd_41', dish_10030298_bill_rate,
'd_42', dish_10030307_bill_rate,
'd_43', dish_10030328_bill_rate,
'd_44', dish_10030335_bill_rate,
'd_45', dish_10140009_bill_rate,
'd_46', dish_14040039_bill_rate,
'd_47', dish_70000778_bill_rate,
'd_48', dish_70000950_bill_rate,
'd_49', dish_70001063_bill_rate,
'd_50', dish_70001171_bill_rate,
'd_51', dish_70002233_bill_rate,
'd_52', dish_70002566_bill_rate,
'd_53', dish_70002873_bill_rate,
'd_54', dish_90000100_bill_rate,
'd_55', dish_90000124_bill_rate,
'd_56', dish_90000430_bill_rate,
'd_57', dish_90002085_bill_rate,
'd_58', dish_90002246_bill_rate,
'd_59', dish_90002717_bill_rate,
'd_60', dish_90003120_bill_rate,
'd_61', dish_90003236_bill_rate,
'd_62', dish_90003351_bill_rate,
'd_63', dish_90003419_bill_rate,
'd_64', dish_90003508_bill_rate,
'd_65', dish_90003693_bill_rate,
'd_66', dish_90003940_bill_rate,
'd_67', dish_90004052_bill_rate,
'd_68', dish_90004087_bill_rate,
'd_69', dish_90004235_bill_rate,
'd_70', dish_90004258_bill_rate,
'd_71', dish_90004334_bill_rate,
'd_72', dish_90004337_bill_rate,
'd_73', dish_90004802_bill_rate,
'd_74', dish_90005002_bill_rate,
'd_75', dish_90005003_bill_rate,
'd_76', dish_90005134_bill_rate,
'd_77', dish_90005150_bill_rate,
'd_78', dish_90005151_bill_rate,
'd_79', dish_90005153_bill_rate,
'd_80', dish_90005154_bill_rate,
'd_81', dish_90005155_bill_rate,
'd_82', dish_90005338_bill_rate,
'd_83', dish_90005339_bill_rate,
'd_84', dish_90005384_bill_rate,
'd_85', dish_90005446_bill_rate,
'd_86', dish_90005518_bill_rate,
'd_87', dish_90005581_bill_rate,
'd_88', dish_90005582_bill_rate,
'd_89', dish_90005634_bill_rate,
'd_90', dish_90005663_bill_rate,
'd_91', dish_90005697_bill_rate,
'd_92', dish_90005698_bill_rate,
'd_93', dish_90005808_bill_rate,
'd_94', dish_90006036_bill_rate,
'd_95', dish_90006038_bill_rate,
'd_96', dish_90006040_bill_rate,
'd_97', dish_90006098_bill_rate,
'd_98', dish_90006102_bill_rate,
'd_99', dish_90006103_bill_rate,
'd_100', dish_90006104_bill_rate,
'd_101', dish_90006105_bill_rate,
'd_102', dish_90006106_bill_rate,
'd_103', dish_90006107_bill_rate,
'd_104', dish_90006108_bill_rate,
'd_105', dish_90006109_bill_rate,
'd_106', dish_90006110_bill_rate,
'd_107', dish_90006177_bill_rate,
'd_108', dish_90006250_bill_rate,
'd_109', dish_90006266_bill_rate,
'd_110', dish_90006421_bill_rate,
'd_111', dish_90006436_bill_rate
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