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
----------------------------------------------- 3009 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3009, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3009'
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
        d_03010013_cnt/bill_cnt dish_03010013_bill_rate,
        d_03010015_cnt/bill_cnt dish_03010015_bill_rate,
        d_03010143_cnt/bill_cnt dish_03010143_bill_rate,
        d_09010009_cnt/bill_cnt dish_09010009_bill_rate,
        d_09010019_cnt/bill_cnt dish_09010019_bill_rate,
        d_09010206_cnt/bill_cnt dish_09010206_bill_rate,
        d_09010232_cnt/bill_cnt dish_09010232_bill_rate,
        d_09010311_cnt/bill_cnt dish_09010311_bill_rate,
        d_09010347_cnt/bill_cnt dish_09010347_bill_rate,
        d_09010359_cnt/bill_cnt dish_09010359_bill_rate,
        d_09010361_cnt/bill_cnt dish_09010361_bill_rate,
        d_09010368_cnt/bill_cnt dish_09010368_bill_rate,
        d_09010414_cnt/bill_cnt dish_09010414_bill_rate,
        d_09010440_cnt/bill_cnt dish_09010440_bill_rate,
        d_09010501_cnt/bill_cnt dish_09010501_bill_rate,
        d_09020517_cnt/bill_cnt dish_09020517_bill_rate,
        d_09040075_cnt/bill_cnt dish_09040075_bill_rate,
        d_09040367_cnt/bill_cnt dish_09040367_bill_rate,
        d_14010366_cnt/bill_cnt dish_14010366_bill_rate,
        d_70000290_cnt/bill_cnt dish_70000290_bill_rate,
        d_70000330_cnt/bill_cnt dish_70000330_bill_rate,
        d_70000584_cnt/bill_cnt dish_70000584_bill_rate,
        d_70000810_cnt/bill_cnt dish_70000810_bill_rate,
        d_70001005_cnt/bill_cnt dish_70001005_bill_rate,
        d_70001182_cnt/bill_cnt dish_70001182_bill_rate,
        d_70001183_cnt/bill_cnt dish_70001183_bill_rate,
        d_70002338_cnt/bill_cnt dish_70002338_bill_rate,
        d_70002347_cnt/bill_cnt dish_70002347_bill_rate,
        d_70002374_cnt/bill_cnt dish_70002374_bill_rate,
        d_90000412_cnt/bill_cnt dish_90000412_bill_rate,
        d_90000427_cnt/bill_cnt dish_90000427_bill_rate,
        d_90000483_cnt/bill_cnt dish_90000483_bill_rate,
        d_90000484_cnt/bill_cnt dish_90000484_bill_rate,
        d_90000699_cnt/bill_cnt dish_90000699_bill_rate,
        d_90000710_cnt/bill_cnt dish_90000710_bill_rate,
        d_90000865_cnt/bill_cnt dish_90000865_bill_rate,
        d_90000933_cnt/bill_cnt dish_90000933_bill_rate,
        d_90001015_cnt/bill_cnt dish_90001015_bill_rate,
        d_90001027_cnt/bill_cnt dish_90001027_bill_rate,
        d_90001048_cnt/bill_cnt dish_90001048_bill_rate,
        d_90001093_cnt/bill_cnt dish_90001093_bill_rate,
        d_90001133_cnt/bill_cnt dish_90001133_bill_rate,
        d_90001281_cnt/bill_cnt dish_90001281_bill_rate,
        d_90001423_cnt/bill_cnt dish_90001423_bill_rate,
        d_90001779_cnt/bill_cnt dish_90001779_bill_rate,
        d_90001875_cnt/bill_cnt dish_90001875_bill_rate,
        d_90002005_cnt/bill_cnt dish_90002005_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002079_cnt/bill_cnt dish_90002079_bill_rate,
        d_90002353_cnt/bill_cnt dish_90002353_bill_rate,
        d_90003288_cnt/bill_cnt dish_90003288_bill_rate,
        d_90003425_cnt/bill_cnt dish_90003425_bill_rate,
        d_90003509_cnt/bill_cnt dish_90003509_bill_rate,
        d_90003698_cnt/bill_cnt dish_90003698_bill_rate,
        d_90003775_cnt/bill_cnt dish_90003775_bill_rate,
        d_90003816_cnt/bill_cnt dish_90003816_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003945_cnt/bill_cnt dish_90003945_bill_rate,
        d_90003949_cnt/bill_cnt dish_90003949_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004062_cnt/bill_cnt dish_90004062_bill_rate,
        d_90004103_cnt/bill_cnt dish_90004103_bill_rate,
        d_90004108_cnt/bill_cnt dish_90004108_bill_rate,
        d_90004203_cnt/bill_cnt dish_90004203_bill_rate,
        d_90004269_cnt/bill_cnt dish_90004269_bill_rate,
        d_90004292_cnt/bill_cnt dish_90004292_bill_rate,
        d_90004348_cnt/bill_cnt dish_90004348_bill_rate,
        d_90004393_cnt/bill_cnt dish_90004393_bill_rate,
        d_90004504_cnt/bill_cnt dish_90004504_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004658_cnt/bill_cnt dish_90004658_bill_rate,
        d_90004659_cnt/bill_cnt dish_90004659_bill_rate,
        d_90004669_cnt/bill_cnt dish_90004669_bill_rate,
        d_90004774_cnt/bill_cnt dish_90004774_bill_rate,
        d_90004777_cnt/bill_cnt dish_90004777_bill_rate,
        d_90004806_cnt/bill_cnt dish_90004806_bill_rate,
        d_90004869_cnt/bill_cnt dish_90004869_bill_rate,
        d_90004884_cnt/bill_cnt dish_90004884_bill_rate,
        d_90004930_cnt/bill_cnt dish_90004930_bill_rate,
        d_90004931_cnt/bill_cnt dish_90004931_bill_rate,
        d_90004932_cnt/bill_cnt dish_90004932_bill_rate,
        d_90004982_cnt/bill_cnt dish_90004982_bill_rate,
        d_90005047_cnt/bill_cnt dish_90005047_bill_rate,
        d_90005107_cnt/bill_cnt dish_90005107_bill_rate,
        d_90005108_cnt/bill_cnt dish_90005108_bill_rate,
        d_90005116_cnt/bill_cnt dish_90005116_bill_rate,
        d_90005119_cnt/bill_cnt dish_90005119_bill_rate,
        d_90005124_cnt/bill_cnt dish_90005124_bill_rate,
        d_90005125_cnt/bill_cnt dish_90005125_bill_rate,
        d_90005126_cnt/bill_cnt dish_90005126_bill_rate,
        d_90005127_cnt/bill_cnt dish_90005127_bill_rate,
        d_90005129_cnt/bill_cnt dish_90005129_bill_rate,
        d_90005130_cnt/bill_cnt dish_90005130_bill_rate,
        d_90005131_cnt/bill_cnt dish_90005131_bill_rate,
        d_90005188_cnt/bill_cnt dish_90005188_bill_rate,
        d_90005249_cnt/bill_cnt dish_90005249_bill_rate,
        d_90005262_cnt/bill_cnt dish_90005262_bill_rate,
        d_90005342_cnt/bill_cnt dish_90005342_bill_rate,
        d_90005383_cnt/bill_cnt dish_90005383_bill_rate,
        d_90005386_cnt/bill_cnt dish_90005386_bill_rate,
        d_90005448_cnt/bill_cnt dish_90005448_bill_rate,
        d_90005459_cnt/bill_cnt dish_90005459_bill_rate,
        d_90005460_cnt/bill_cnt dish_90005460_bill_rate,
        d_90005461_cnt/bill_cnt dish_90005461_bill_rate,
        d_90005505_cnt/bill_cnt dish_90005505_bill_rate,
        d_90005519_cnt/bill_cnt dish_90005519_bill_rate,
        d_90005520_cnt/bill_cnt dish_90005520_bill_rate,
        d_90005526_cnt/bill_cnt dish_90005526_bill_rate,
        d_90005531_cnt/bill_cnt dish_90005531_bill_rate,
        d_90005533_cnt/bill_cnt dish_90005533_bill_rate,
        d_90005534_cnt/bill_cnt dish_90005534_bill_rate,
        d_90005591_cnt/bill_cnt dish_90005591_bill_rate,
        d_90005593_cnt/bill_cnt dish_90005593_bill_rate,
        d_90005595_cnt/bill_cnt dish_90005595_bill_rate,
        d_90005618_cnt/bill_cnt dish_90005618_bill_rate,
        d_90005620_cnt/bill_cnt dish_90005620_bill_rate,
        d_90005621_cnt/bill_cnt dish_90005621_bill_rate,
        d_90005631_cnt/bill_cnt dish_90005631_bill_rate,
        d_90005635_cnt/bill_cnt dish_90005635_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005679_cnt/bill_cnt dish_90005679_bill_rate,
        d_90005703_cnt/bill_cnt dish_90005703_bill_rate,
        d_90005728_cnt/bill_cnt dish_90005728_bill_rate,
        d_90005789_cnt/bill_cnt dish_90005789_bill_rate,
        d_90005832_cnt/bill_cnt dish_90005832_bill_rate,
        d_90005907_cnt/bill_cnt dish_90005907_bill_rate,
        d_90005910_cnt/bill_cnt dish_90005910_bill_rate,
        d_90005913_cnt/bill_cnt dish_90005913_bill_rate,
        d_90005919_cnt/bill_cnt dish_90005919_bill_rate,
        d_90005931_cnt/bill_cnt dish_90005931_bill_rate,
        d_90005933_cnt/bill_cnt dish_90005933_bill_rate,
        d_90005971_cnt/bill_cnt dish_90005971_bill_rate,
        d_90005998_cnt/bill_cnt dish_90005998_bill_rate,
        d_90006241_cnt/bill_cnt dish_90006241_bill_rate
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
      'd_0', dish_03010013_bill_rate,
'd_1', dish_03010015_bill_rate,
'd_2', dish_03010143_bill_rate,
'd_3', dish_09010009_bill_rate,
'd_4', dish_09010019_bill_rate,
'd_5', dish_09010206_bill_rate,
'd_6', dish_09010232_bill_rate,
'd_7', dish_09010311_bill_rate,
'd_8', dish_09010347_bill_rate,
'd_9', dish_09010359_bill_rate,
'd_10', dish_09010361_bill_rate,
'd_11', dish_09010368_bill_rate,
'd_12', dish_09010414_bill_rate,
'd_13', dish_09010440_bill_rate,
'd_14', dish_09010501_bill_rate,
'd_15', dish_09020517_bill_rate,
'd_16', dish_09040075_bill_rate,
'd_17', dish_09040367_bill_rate,
'd_18', dish_14010366_bill_rate,
'd_19', dish_70000290_bill_rate,
'd_20', dish_70000330_bill_rate,
'd_21', dish_70000584_bill_rate,
'd_22', dish_70000810_bill_rate,
'd_23', dish_70001005_bill_rate,
'd_24', dish_70001182_bill_rate,
'd_25', dish_70001183_bill_rate,
'd_26', dish_70002338_bill_rate,
'd_27', dish_70002347_bill_rate,
'd_28', dish_70002374_bill_rate,
'd_29', dish_90000412_bill_rate,
'd_30', dish_90000427_bill_rate,
'd_31', dish_90000483_bill_rate,
'd_32', dish_90000484_bill_rate,
'd_33', dish_90000699_bill_rate,
'd_34', dish_90000710_bill_rate,
'd_35', dish_90000865_bill_rate,
'd_36', dish_90000933_bill_rate,
'd_37', dish_90001015_bill_rate,
'd_38', dish_90001027_bill_rate,
'd_39', dish_90001048_bill_rate,
'd_40', dish_90001093_bill_rate,
'd_41', dish_90001133_bill_rate,
'd_42', dish_90001281_bill_rate,
'd_43', dish_90001423_bill_rate,
'd_44', dish_90001779_bill_rate,
'd_45', dish_90001875_bill_rate,
'd_46', dish_90002005_bill_rate,
'd_47', dish_90002013_bill_rate,
'd_48', dish_90002079_bill_rate,
'd_49', dish_90002353_bill_rate,
'd_50', dish_90003288_bill_rate,
'd_51', dish_90003425_bill_rate,
'd_52', dish_90003509_bill_rate,
'd_53', dish_90003698_bill_rate,
'd_54', dish_90003775_bill_rate,
'd_55', dish_90003816_bill_rate,
'd_56', dish_90003886_bill_rate,
'd_57', dish_90003945_bill_rate,
'd_58', dish_90003949_bill_rate,
'd_59', dish_90003977_bill_rate,
'd_60', dish_90003978_bill_rate,
'd_61', dish_90004062_bill_rate,
'd_62', dish_90004103_bill_rate,
'd_63', dish_90004108_bill_rate,
'd_64', dish_90004203_bill_rate,
'd_65', dish_90004269_bill_rate,
'd_66', dish_90004292_bill_rate,
'd_67', dish_90004348_bill_rate,
'd_68', dish_90004393_bill_rate,
'd_69', dish_90004504_bill_rate,
'd_70', dish_90004507_bill_rate,
'd_71', dish_90004658_bill_rate,
'd_72', dish_90004659_bill_rate,
'd_73', dish_90004669_bill_rate,
'd_74', dish_90004774_bill_rate,
'd_75', dish_90004777_bill_rate,
'd_76', dish_90004806_bill_rate,
'd_77', dish_90004869_bill_rate,
'd_78', dish_90004884_bill_rate,
'd_79', dish_90004930_bill_rate,
'd_80', dish_90004931_bill_rate,
'd_81', dish_90004932_bill_rate,
'd_82', dish_90004982_bill_rate,
'd_83', dish_90005047_bill_rate,
'd_84', dish_90005107_bill_rate,
'd_85', dish_90005108_bill_rate,
'd_86', dish_90005116_bill_rate,
'd_87', dish_90005119_bill_rate,
'd_88', dish_90005124_bill_rate,
'd_89', dish_90005125_bill_rate,
'd_90', dish_90005126_bill_rate,
'd_91', dish_90005127_bill_rate,
'd_92', dish_90005129_bill_rate,
'd_93', dish_90005130_bill_rate,
'd_94', dish_90005131_bill_rate,
'd_95', dish_90005188_bill_rate,
'd_96', dish_90005249_bill_rate,
'd_97', dish_90005262_bill_rate,
'd_98', dish_90005342_bill_rate,
'd_99', dish_90005383_bill_rate,
'd_100', dish_90005386_bill_rate,
'd_101', dish_90005448_bill_rate,
'd_102', dish_90005459_bill_rate,
'd_103', dish_90005460_bill_rate,
'd_104', dish_90005461_bill_rate,
'd_105', dish_90005505_bill_rate,
'd_106', dish_90005519_bill_rate,
'd_107', dish_90005520_bill_rate,
'd_108', dish_90005526_bill_rate,
'd_109', dish_90005531_bill_rate,
'd_110', dish_90005533_bill_rate,
'd_111', dish_90005534_bill_rate,
'd_112', dish_90005591_bill_rate,
'd_113', dish_90005593_bill_rate,
'd_114', dish_90005595_bill_rate,
'd_115', dish_90005618_bill_rate,
'd_116', dish_90005620_bill_rate,
'd_117', dish_90005621_bill_rate,
'd_118', dish_90005631_bill_rate,
'd_119', dish_90005635_bill_rate,
'd_120', dish_90005659_bill_rate,
'd_121', dish_90005679_bill_rate,
'd_122', dish_90005703_bill_rate,
'd_123', dish_90005728_bill_rate,
'd_124', dish_90005789_bill_rate,
'd_125', dish_90005832_bill_rate,
'd_126', dish_90005907_bill_rate,
'd_127', dish_90005910_bill_rate,
'd_128', dish_90005913_bill_rate,
'd_129', dish_90005919_bill_rate,
'd_130', dish_90005931_bill_rate,
'd_131', dish_90005933_bill_rate,
'd_132', dish_90005971_bill_rate,
'd_133', dish_90005998_bill_rate,
'd_134', dish_90006241_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3009, data_type='candidate')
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
        d_03010013_cnt/bill_cnt dish_03010013_bill_rate,
        d_03010015_cnt/bill_cnt dish_03010015_bill_rate,
        d_03010143_cnt/bill_cnt dish_03010143_bill_rate,
        d_09010009_cnt/bill_cnt dish_09010009_bill_rate,
        d_09010019_cnt/bill_cnt dish_09010019_bill_rate,
        d_09010206_cnt/bill_cnt dish_09010206_bill_rate,
        d_09010232_cnt/bill_cnt dish_09010232_bill_rate,
        d_09010311_cnt/bill_cnt dish_09010311_bill_rate,
        d_09010347_cnt/bill_cnt dish_09010347_bill_rate,
        d_09010359_cnt/bill_cnt dish_09010359_bill_rate,
        d_09010361_cnt/bill_cnt dish_09010361_bill_rate,
        d_09010368_cnt/bill_cnt dish_09010368_bill_rate,
        d_09010414_cnt/bill_cnt dish_09010414_bill_rate,
        d_09010440_cnt/bill_cnt dish_09010440_bill_rate,
        d_09010501_cnt/bill_cnt dish_09010501_bill_rate,
        d_09020517_cnt/bill_cnt dish_09020517_bill_rate,
        d_09040075_cnt/bill_cnt dish_09040075_bill_rate,
        d_09040367_cnt/bill_cnt dish_09040367_bill_rate,
        d_14010366_cnt/bill_cnt dish_14010366_bill_rate,
        d_70000290_cnt/bill_cnt dish_70000290_bill_rate,
        d_70000330_cnt/bill_cnt dish_70000330_bill_rate,
        d_70000584_cnt/bill_cnt dish_70000584_bill_rate,
        d_70000810_cnt/bill_cnt dish_70000810_bill_rate,
        d_70001005_cnt/bill_cnt dish_70001005_bill_rate,
        d_70001182_cnt/bill_cnt dish_70001182_bill_rate,
        d_70001183_cnt/bill_cnt dish_70001183_bill_rate,
        d_70002338_cnt/bill_cnt dish_70002338_bill_rate,
        d_70002347_cnt/bill_cnt dish_70002347_bill_rate,
        d_70002374_cnt/bill_cnt dish_70002374_bill_rate,
        d_90000412_cnt/bill_cnt dish_90000412_bill_rate,
        d_90000427_cnt/bill_cnt dish_90000427_bill_rate,
        d_90000483_cnt/bill_cnt dish_90000483_bill_rate,
        d_90000484_cnt/bill_cnt dish_90000484_bill_rate,
        d_90000699_cnt/bill_cnt dish_90000699_bill_rate,
        d_90000710_cnt/bill_cnt dish_90000710_bill_rate,
        d_90000865_cnt/bill_cnt dish_90000865_bill_rate,
        d_90000933_cnt/bill_cnt dish_90000933_bill_rate,
        d_90001015_cnt/bill_cnt dish_90001015_bill_rate,
        d_90001027_cnt/bill_cnt dish_90001027_bill_rate,
        d_90001048_cnt/bill_cnt dish_90001048_bill_rate,
        d_90001093_cnt/bill_cnt dish_90001093_bill_rate,
        d_90001133_cnt/bill_cnt dish_90001133_bill_rate,
        d_90001281_cnt/bill_cnt dish_90001281_bill_rate,
        d_90001423_cnt/bill_cnt dish_90001423_bill_rate,
        d_90001779_cnt/bill_cnt dish_90001779_bill_rate,
        d_90001875_cnt/bill_cnt dish_90001875_bill_rate,
        d_90002005_cnt/bill_cnt dish_90002005_bill_rate,
        d_90002013_cnt/bill_cnt dish_90002013_bill_rate,
        d_90002079_cnt/bill_cnt dish_90002079_bill_rate,
        d_90002353_cnt/bill_cnt dish_90002353_bill_rate,
        d_90003288_cnt/bill_cnt dish_90003288_bill_rate,
        d_90003425_cnt/bill_cnt dish_90003425_bill_rate,
        d_90003509_cnt/bill_cnt dish_90003509_bill_rate,
        d_90003698_cnt/bill_cnt dish_90003698_bill_rate,
        d_90003775_cnt/bill_cnt dish_90003775_bill_rate,
        d_90003816_cnt/bill_cnt dish_90003816_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003945_cnt/bill_cnt dish_90003945_bill_rate,
        d_90003949_cnt/bill_cnt dish_90003949_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004062_cnt/bill_cnt dish_90004062_bill_rate,
        d_90004103_cnt/bill_cnt dish_90004103_bill_rate,
        d_90004108_cnt/bill_cnt dish_90004108_bill_rate,
        d_90004203_cnt/bill_cnt dish_90004203_bill_rate,
        d_90004269_cnt/bill_cnt dish_90004269_bill_rate,
        d_90004292_cnt/bill_cnt dish_90004292_bill_rate,
        d_90004348_cnt/bill_cnt dish_90004348_bill_rate,
        d_90004393_cnt/bill_cnt dish_90004393_bill_rate,
        d_90004504_cnt/bill_cnt dish_90004504_bill_rate,
        d_90004507_cnt/bill_cnt dish_90004507_bill_rate,
        d_90004658_cnt/bill_cnt dish_90004658_bill_rate,
        d_90004659_cnt/bill_cnt dish_90004659_bill_rate,
        d_90004669_cnt/bill_cnt dish_90004669_bill_rate,
        d_90004774_cnt/bill_cnt dish_90004774_bill_rate,
        d_90004777_cnt/bill_cnt dish_90004777_bill_rate,
        d_90004806_cnt/bill_cnt dish_90004806_bill_rate,
        d_90004869_cnt/bill_cnt dish_90004869_bill_rate,
        d_90004884_cnt/bill_cnt dish_90004884_bill_rate,
        d_90004930_cnt/bill_cnt dish_90004930_bill_rate,
        d_90004931_cnt/bill_cnt dish_90004931_bill_rate,
        d_90004932_cnt/bill_cnt dish_90004932_bill_rate,
        d_90004982_cnt/bill_cnt dish_90004982_bill_rate,
        d_90005047_cnt/bill_cnt dish_90005047_bill_rate,
        d_90005107_cnt/bill_cnt dish_90005107_bill_rate,
        d_90005108_cnt/bill_cnt dish_90005108_bill_rate,
        d_90005116_cnt/bill_cnt dish_90005116_bill_rate,
        d_90005119_cnt/bill_cnt dish_90005119_bill_rate,
        d_90005124_cnt/bill_cnt dish_90005124_bill_rate,
        d_90005125_cnt/bill_cnt dish_90005125_bill_rate,
        d_90005126_cnt/bill_cnt dish_90005126_bill_rate,
        d_90005127_cnt/bill_cnt dish_90005127_bill_rate,
        d_90005129_cnt/bill_cnt dish_90005129_bill_rate,
        d_90005130_cnt/bill_cnt dish_90005130_bill_rate,
        d_90005131_cnt/bill_cnt dish_90005131_bill_rate,
        d_90005188_cnt/bill_cnt dish_90005188_bill_rate,
        d_90005249_cnt/bill_cnt dish_90005249_bill_rate,
        d_90005262_cnt/bill_cnt dish_90005262_bill_rate,
        d_90005342_cnt/bill_cnt dish_90005342_bill_rate,
        d_90005383_cnt/bill_cnt dish_90005383_bill_rate,
        d_90005386_cnt/bill_cnt dish_90005386_bill_rate,
        d_90005448_cnt/bill_cnt dish_90005448_bill_rate,
        d_90005459_cnt/bill_cnt dish_90005459_bill_rate,
        d_90005460_cnt/bill_cnt dish_90005460_bill_rate,
        d_90005461_cnt/bill_cnt dish_90005461_bill_rate,
        d_90005505_cnt/bill_cnt dish_90005505_bill_rate,
        d_90005519_cnt/bill_cnt dish_90005519_bill_rate,
        d_90005520_cnt/bill_cnt dish_90005520_bill_rate,
        d_90005526_cnt/bill_cnt dish_90005526_bill_rate,
        d_90005531_cnt/bill_cnt dish_90005531_bill_rate,
        d_90005533_cnt/bill_cnt dish_90005533_bill_rate,
        d_90005534_cnt/bill_cnt dish_90005534_bill_rate,
        d_90005591_cnt/bill_cnt dish_90005591_bill_rate,
        d_90005593_cnt/bill_cnt dish_90005593_bill_rate,
        d_90005595_cnt/bill_cnt dish_90005595_bill_rate,
        d_90005618_cnt/bill_cnt dish_90005618_bill_rate,
        d_90005620_cnt/bill_cnt dish_90005620_bill_rate,
        d_90005621_cnt/bill_cnt dish_90005621_bill_rate,
        d_90005631_cnt/bill_cnt dish_90005631_bill_rate,
        d_90005635_cnt/bill_cnt dish_90005635_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005679_cnt/bill_cnt dish_90005679_bill_rate,
        d_90005703_cnt/bill_cnt dish_90005703_bill_rate,
        d_90005728_cnt/bill_cnt dish_90005728_bill_rate,
        d_90005789_cnt/bill_cnt dish_90005789_bill_rate,
        d_90005832_cnt/bill_cnt dish_90005832_bill_rate,
        d_90005907_cnt/bill_cnt dish_90005907_bill_rate,
        d_90005910_cnt/bill_cnt dish_90005910_bill_rate,
        d_90005913_cnt/bill_cnt dish_90005913_bill_rate,
        d_90005919_cnt/bill_cnt dish_90005919_bill_rate,
        d_90005931_cnt/bill_cnt dish_90005931_bill_rate,
        d_90005933_cnt/bill_cnt dish_90005933_bill_rate,
        d_90005971_cnt/bill_cnt dish_90005971_bill_rate,
        d_90005998_cnt/bill_cnt dish_90005998_bill_rate,
        d_90006241_cnt/bill_cnt dish_90006241_bill_rate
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
        'd_0', dish_03010013_bill_rate,
'd_1', dish_03010015_bill_rate,
'd_2', dish_03010143_bill_rate,
'd_3', dish_09010009_bill_rate,
'd_4', dish_09010019_bill_rate,
'd_5', dish_09010206_bill_rate,
'd_6', dish_09010232_bill_rate,
'd_7', dish_09010311_bill_rate,
'd_8', dish_09010347_bill_rate,
'd_9', dish_09010359_bill_rate,
'd_10', dish_09010361_bill_rate,
'd_11', dish_09010368_bill_rate,
'd_12', dish_09010414_bill_rate,
'd_13', dish_09010440_bill_rate,
'd_14', dish_09010501_bill_rate,
'd_15', dish_09020517_bill_rate,
'd_16', dish_09040075_bill_rate,
'd_17', dish_09040367_bill_rate,
'd_18', dish_14010366_bill_rate,
'd_19', dish_70000290_bill_rate,
'd_20', dish_70000330_bill_rate,
'd_21', dish_70000584_bill_rate,
'd_22', dish_70000810_bill_rate,
'd_23', dish_70001005_bill_rate,
'd_24', dish_70001182_bill_rate,
'd_25', dish_70001183_bill_rate,
'd_26', dish_70002338_bill_rate,
'd_27', dish_70002347_bill_rate,
'd_28', dish_70002374_bill_rate,
'd_29', dish_90000412_bill_rate,
'd_30', dish_90000427_bill_rate,
'd_31', dish_90000483_bill_rate,
'd_32', dish_90000484_bill_rate,
'd_33', dish_90000699_bill_rate,
'd_34', dish_90000710_bill_rate,
'd_35', dish_90000865_bill_rate,
'd_36', dish_90000933_bill_rate,
'd_37', dish_90001015_bill_rate,
'd_38', dish_90001027_bill_rate,
'd_39', dish_90001048_bill_rate,
'd_40', dish_90001093_bill_rate,
'd_41', dish_90001133_bill_rate,
'd_42', dish_90001281_bill_rate,
'd_43', dish_90001423_bill_rate,
'd_44', dish_90001779_bill_rate,
'd_45', dish_90001875_bill_rate,
'd_46', dish_90002005_bill_rate,
'd_47', dish_90002013_bill_rate,
'd_48', dish_90002079_bill_rate,
'd_49', dish_90002353_bill_rate,
'd_50', dish_90003288_bill_rate,
'd_51', dish_90003425_bill_rate,
'd_52', dish_90003509_bill_rate,
'd_53', dish_90003698_bill_rate,
'd_54', dish_90003775_bill_rate,
'd_55', dish_90003816_bill_rate,
'd_56', dish_90003886_bill_rate,
'd_57', dish_90003945_bill_rate,
'd_58', dish_90003949_bill_rate,
'd_59', dish_90003977_bill_rate,
'd_60', dish_90003978_bill_rate,
'd_61', dish_90004062_bill_rate,
'd_62', dish_90004103_bill_rate,
'd_63', dish_90004108_bill_rate,
'd_64', dish_90004203_bill_rate,
'd_65', dish_90004269_bill_rate,
'd_66', dish_90004292_bill_rate,
'd_67', dish_90004348_bill_rate,
'd_68', dish_90004393_bill_rate,
'd_69', dish_90004504_bill_rate,
'd_70', dish_90004507_bill_rate,
'd_71', dish_90004658_bill_rate,
'd_72', dish_90004659_bill_rate,
'd_73', dish_90004669_bill_rate,
'd_74', dish_90004774_bill_rate,
'd_75', dish_90004777_bill_rate,
'd_76', dish_90004806_bill_rate,
'd_77', dish_90004869_bill_rate,
'd_78', dish_90004884_bill_rate,
'd_79', dish_90004930_bill_rate,
'd_80', dish_90004931_bill_rate,
'd_81', dish_90004932_bill_rate,
'd_82', dish_90004982_bill_rate,
'd_83', dish_90005047_bill_rate,
'd_84', dish_90005107_bill_rate,
'd_85', dish_90005108_bill_rate,
'd_86', dish_90005116_bill_rate,
'd_87', dish_90005119_bill_rate,
'd_88', dish_90005124_bill_rate,
'd_89', dish_90005125_bill_rate,
'd_90', dish_90005126_bill_rate,
'd_91', dish_90005127_bill_rate,
'd_92', dish_90005129_bill_rate,
'd_93', dish_90005130_bill_rate,
'd_94', dish_90005131_bill_rate,
'd_95', dish_90005188_bill_rate,
'd_96', dish_90005249_bill_rate,
'd_97', dish_90005262_bill_rate,
'd_98', dish_90005342_bill_rate,
'd_99', dish_90005383_bill_rate,
'd_100', dish_90005386_bill_rate,
'd_101', dish_90005448_bill_rate,
'd_102', dish_90005459_bill_rate,
'd_103', dish_90005460_bill_rate,
'd_104', dish_90005461_bill_rate,
'd_105', dish_90005505_bill_rate,
'd_106', dish_90005519_bill_rate,
'd_107', dish_90005520_bill_rate,
'd_108', dish_90005526_bill_rate,
'd_109', dish_90005531_bill_rate,
'd_110', dish_90005533_bill_rate,
'd_111', dish_90005534_bill_rate,
'd_112', dish_90005591_bill_rate,
'd_113', dish_90005593_bill_rate,
'd_114', dish_90005595_bill_rate,
'd_115', dish_90005618_bill_rate,
'd_116', dish_90005620_bill_rate,
'd_117', dish_90005621_bill_rate,
'd_118', dish_90005631_bill_rate,
'd_119', dish_90005635_bill_rate,
'd_120', dish_90005659_bill_rate,
'd_121', dish_90005679_bill_rate,
'd_122', dish_90005703_bill_rate,
'd_123', dish_90005728_bill_rate,
'd_124', dish_90005789_bill_rate,
'd_125', dish_90005832_bill_rate,
'd_126', dish_90005907_bill_rate,
'd_127', dish_90005910_bill_rate,
'd_128', dish_90005913_bill_rate,
'd_129', dish_90005919_bill_rate,
'd_130', dish_90005931_bill_rate,
'd_131', dish_90005933_bill_rate,
'd_132', dish_90005971_bill_rate,
'd_133', dish_90005998_bill_rate,
'd_134', dish_90006241_bill_rate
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

