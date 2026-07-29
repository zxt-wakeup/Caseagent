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
----------------------------------------------- 3008 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3008, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3008'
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
        d_03010063_cnt/bill_cnt dish_03010063_bill_rate,
        d_09020436_cnt/bill_cnt dish_09020436_bill_rate,
        d_09020442_cnt/bill_cnt dish_09020442_bill_rate,
        d_09030021_cnt/bill_cnt dish_09030021_bill_rate,
        d_09030029_cnt/bill_cnt dish_09030029_bill_rate,
        d_09030031_cnt/bill_cnt dish_09030031_bill_rate,
        d_09030035_cnt/bill_cnt dish_09030035_bill_rate,
        d_09030065_cnt/bill_cnt dish_09030065_bill_rate,
        d_09030075_cnt/bill_cnt dish_09030075_bill_rate,
        d_09030101_cnt/bill_cnt dish_09030101_bill_rate,
        d_09030113_cnt/bill_cnt dish_09030113_bill_rate,
        d_09030119_cnt/bill_cnt dish_09030119_bill_rate,
        d_09030143_cnt/bill_cnt dish_09030143_bill_rate,
        d_09030176_cnt/bill_cnt dish_09030176_bill_rate,
        d_09030442_cnt/bill_cnt dish_09030442_bill_rate,
        d_09030456_cnt/bill_cnt dish_09030456_bill_rate,
        d_09030459_cnt/bill_cnt dish_09030459_bill_rate,
        d_09030469_cnt/bill_cnt dish_09030469_bill_rate,
        d_09030482_cnt/bill_cnt dish_09030482_bill_rate,
        d_09040069_cnt/bill_cnt dish_09040069_bill_rate,
        d_09050035_cnt/bill_cnt dish_09050035_bill_rate,
        d_70000648_cnt/bill_cnt dish_70000648_bill_rate,
        d_70001140_cnt/bill_cnt dish_70001140_bill_rate,
        d_70001475_cnt/bill_cnt dish_70001475_bill_rate,
        d_70001476_cnt/bill_cnt dish_70001476_bill_rate,
        d_70003012_cnt/bill_cnt dish_70003012_bill_rate,
        d_90000261_cnt/bill_cnt dish_90000261_bill_rate,
        d_90001429_cnt/bill_cnt dish_90001429_bill_rate,
        d_90001591_cnt/bill_cnt dish_90001591_bill_rate,
        d_90001883_cnt/bill_cnt dish_90001883_bill_rate,
        d_90001900_cnt/bill_cnt dish_90001900_bill_rate,
        d_90002140_cnt/bill_cnt dish_90002140_bill_rate,
        d_90002442_cnt/bill_cnt dish_90002442_bill_rate,
        d_90003452_cnt/bill_cnt dish_90003452_bill_rate,
        d_90003728_cnt/bill_cnt dish_90003728_bill_rate,
        d_90003739_cnt/bill_cnt dish_90003739_bill_rate,
        d_90003741_cnt/bill_cnt dish_90003741_bill_rate,
        d_90003742_cnt/bill_cnt dish_90003742_bill_rate,
        d_90003743_cnt/bill_cnt dish_90003743_bill_rate,
        d_90003744_cnt/bill_cnt dish_90003744_bill_rate,
        d_90003745_cnt/bill_cnt dish_90003745_bill_rate,
        d_90003746_cnt/bill_cnt dish_90003746_bill_rate,
        d_90003748_cnt/bill_cnt dish_90003748_bill_rate,
        d_90003749_cnt/bill_cnt dish_90003749_bill_rate,
        d_90003750_cnt/bill_cnt dish_90003750_bill_rate,
        d_90003751_cnt/bill_cnt dish_90003751_bill_rate,
        d_90003752_cnt/bill_cnt dish_90003752_bill_rate,
        d_90003753_cnt/bill_cnt dish_90003753_bill_rate,
        d_90003758_cnt/bill_cnt dish_90003758_bill_rate,
        d_90003759_cnt/bill_cnt dish_90003759_bill_rate,
        d_90003760_cnt/bill_cnt dish_90003760_bill_rate,
        d_90004071_cnt/bill_cnt dish_90004071_bill_rate,
        d_90004265_cnt/bill_cnt dish_90004265_bill_rate,
        d_90004268_cnt/bill_cnt dish_90004268_bill_rate,
        d_90004636_cnt/bill_cnt dish_90004636_bill_rate,
        d_90005012_cnt/bill_cnt dish_90005012_bill_rate,
        d_90005017_cnt/bill_cnt dish_90005017_bill_rate,
        d_90005053_cnt/bill_cnt dish_90005053_bill_rate,
        d_90005054_cnt/bill_cnt dish_90005054_bill_rate,
        d_90005132_cnt/bill_cnt dish_90005132_bill_rate,
        d_90005133_cnt/bill_cnt dish_90005133_bill_rate,
        d_90005311_cnt/bill_cnt dish_90005311_bill_rate,
        d_90005314_cnt/bill_cnt dish_90005314_bill_rate,
        d_90005324_cnt/bill_cnt dish_90005324_bill_rate,
        d_90005325_cnt/bill_cnt dish_90005325_bill_rate,
        d_90005326_cnt/bill_cnt dish_90005326_bill_rate,
        d_90005328_cnt/bill_cnt dish_90005328_bill_rate,
        d_90005509_cnt/bill_cnt dish_90005509_bill_rate,
        d_90005510_cnt/bill_cnt dish_90005510_bill_rate,
        d_90005737_cnt/bill_cnt dish_90005737_bill_rate,
        d_90005846_cnt/bill_cnt dish_90005846_bill_rate,
        d_90005875_cnt/bill_cnt dish_90005875_bill_rate,
        d_90005876_cnt/bill_cnt dish_90005876_bill_rate,
        d_90005882_cnt/bill_cnt dish_90005882_bill_rate,
        d_90006066_cnt/bill_cnt dish_90006066_bill_rate,
        d_90006069_cnt/bill_cnt dish_90006069_bill_rate,
        d_90006149_cnt/bill_cnt dish_90006149_bill_rate,
        d_90006183_cnt/bill_cnt dish_90006183_bill_rate,
        d_90006236_cnt/bill_cnt dish_90006236_bill_rate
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
'd_0', dish_03010063_bill_rate,
'd_1', dish_09020436_bill_rate,
'd_2', dish_09020442_bill_rate,
'd_3', dish_09030021_bill_rate,
'd_4', dish_09030029_bill_rate,
'd_5', dish_09030031_bill_rate,
'd_6', dish_09030035_bill_rate,
'd_7', dish_09030065_bill_rate,
'd_8', dish_09030075_bill_rate,
'd_9', dish_09030101_bill_rate,
'd_10', dish_09030113_bill_rate,
'd_11', dish_09030119_bill_rate,
'd_12', dish_09030143_bill_rate,
'd_13', dish_09030176_bill_rate,
'd_14', dish_09030442_bill_rate,
'd_15', dish_09030456_bill_rate,
'd_16', dish_09030459_bill_rate,
'd_17', dish_09030469_bill_rate,
'd_18', dish_09030482_bill_rate,
'd_19', dish_09040069_bill_rate,
'd_20', dish_09050035_bill_rate,
'd_21', dish_70000648_bill_rate,
'd_22', dish_70001140_bill_rate,
'd_23', dish_70001475_bill_rate,
'd_24', dish_70001476_bill_rate,
'd_25', dish_70003012_bill_rate,
'd_26', dish_90000261_bill_rate,
'd_27', dish_90001429_bill_rate,
'd_28', dish_90001591_bill_rate,
'd_29', dish_90001883_bill_rate,
'd_30', dish_90001900_bill_rate,
'd_31', dish_90002140_bill_rate,
'd_32', dish_90002442_bill_rate,
'd_33', dish_90003452_bill_rate,
'd_34', dish_90003728_bill_rate,
'd_35', dish_90003739_bill_rate,
'd_36', dish_90003741_bill_rate,
'd_37', dish_90003742_bill_rate,
'd_38', dish_90003743_bill_rate,
'd_39', dish_90003744_bill_rate,
'd_40', dish_90003745_bill_rate,
'd_41', dish_90003746_bill_rate,
'd_42', dish_90003748_bill_rate,
'd_43', dish_90003749_bill_rate,
'd_44', dish_90003750_bill_rate,
'd_45', dish_90003751_bill_rate,
'd_46', dish_90003752_bill_rate,
'd_47', dish_90003753_bill_rate,
'd_48', dish_90003758_bill_rate,
'd_49', dish_90003759_bill_rate,
'd_50', dish_90003760_bill_rate,
'd_51', dish_90004071_bill_rate,
'd_52', dish_90004265_bill_rate,
'd_53', dish_90004268_bill_rate,
'd_54', dish_90004636_bill_rate,
'd_55', dish_90005012_bill_rate,
'd_56', dish_90005017_bill_rate,
'd_57', dish_90005053_bill_rate,
'd_58', dish_90005054_bill_rate,
'd_59', dish_90005132_bill_rate,
'd_60', dish_90005133_bill_rate,
'd_61', dish_90005311_bill_rate,
'd_62', dish_90005314_bill_rate,
'd_63', dish_90005324_bill_rate,
'd_64', dish_90005325_bill_rate,
'd_65', dish_90005326_bill_rate,
'd_66', dish_90005328_bill_rate,
'd_67', dish_90005509_bill_rate,
'd_68', dish_90005510_bill_rate,
'd_69', dish_90005737_bill_rate,
'd_70', dish_90005846_bill_rate,
'd_71', dish_90005875_bill_rate,
'd_72', dish_90005876_bill_rate,
'd_73', dish_90005882_bill_rate,
'd_74', dish_90006066_bill_rate,
'd_75', dish_90006069_bill_rate,
'd_76', dish_90006149_bill_rate,
'd_77', dish_90006183_bill_rate,
'd_78', dish_90006236_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3008, data_type='candidate')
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
        d_03010063_cnt/bill_cnt dish_03010063_bill_rate,
        d_09020436_cnt/bill_cnt dish_09020436_bill_rate,
        d_09020442_cnt/bill_cnt dish_09020442_bill_rate,
        d_09030021_cnt/bill_cnt dish_09030021_bill_rate,
        d_09030029_cnt/bill_cnt dish_09030029_bill_rate,
        d_09030031_cnt/bill_cnt dish_09030031_bill_rate,
        d_09030035_cnt/bill_cnt dish_09030035_bill_rate,
        d_09030065_cnt/bill_cnt dish_09030065_bill_rate,
        d_09030075_cnt/bill_cnt dish_09030075_bill_rate,
        d_09030101_cnt/bill_cnt dish_09030101_bill_rate,
        d_09030113_cnt/bill_cnt dish_09030113_bill_rate,
        d_09030119_cnt/bill_cnt dish_09030119_bill_rate,
        d_09030143_cnt/bill_cnt dish_09030143_bill_rate,
        d_09030176_cnt/bill_cnt dish_09030176_bill_rate,
        d_09030442_cnt/bill_cnt dish_09030442_bill_rate,
        d_09030456_cnt/bill_cnt dish_09030456_bill_rate,
        d_09030459_cnt/bill_cnt dish_09030459_bill_rate,
        d_09030469_cnt/bill_cnt dish_09030469_bill_rate,
        d_09030482_cnt/bill_cnt dish_09030482_bill_rate,
        d_09040069_cnt/bill_cnt dish_09040069_bill_rate,
        d_09050035_cnt/bill_cnt dish_09050035_bill_rate,
        d_70000648_cnt/bill_cnt dish_70000648_bill_rate,
        d_70001140_cnt/bill_cnt dish_70001140_bill_rate,
        d_70001475_cnt/bill_cnt dish_70001475_bill_rate,
        d_70001476_cnt/bill_cnt dish_70001476_bill_rate,
        d_70003012_cnt/bill_cnt dish_70003012_bill_rate,
        d_90000261_cnt/bill_cnt dish_90000261_bill_rate,
        d_90001429_cnt/bill_cnt dish_90001429_bill_rate,
        d_90001591_cnt/bill_cnt dish_90001591_bill_rate,
        d_90001883_cnt/bill_cnt dish_90001883_bill_rate,
        d_90001900_cnt/bill_cnt dish_90001900_bill_rate,
        d_90002140_cnt/bill_cnt dish_90002140_bill_rate,
        d_90002442_cnt/bill_cnt dish_90002442_bill_rate,
        d_90003452_cnt/bill_cnt dish_90003452_bill_rate,
        d_90003728_cnt/bill_cnt dish_90003728_bill_rate,
        d_90003739_cnt/bill_cnt dish_90003739_bill_rate,
        d_90003741_cnt/bill_cnt dish_90003741_bill_rate,
        d_90003742_cnt/bill_cnt dish_90003742_bill_rate,
        d_90003743_cnt/bill_cnt dish_90003743_bill_rate,
        d_90003744_cnt/bill_cnt dish_90003744_bill_rate,
        d_90003745_cnt/bill_cnt dish_90003745_bill_rate,
        d_90003746_cnt/bill_cnt dish_90003746_bill_rate,
        d_90003748_cnt/bill_cnt dish_90003748_bill_rate,
        d_90003749_cnt/bill_cnt dish_90003749_bill_rate,
        d_90003750_cnt/bill_cnt dish_90003750_bill_rate,
        d_90003751_cnt/bill_cnt dish_90003751_bill_rate,
        d_90003752_cnt/bill_cnt dish_90003752_bill_rate,
        d_90003753_cnt/bill_cnt dish_90003753_bill_rate,
        d_90003758_cnt/bill_cnt dish_90003758_bill_rate,
        d_90003759_cnt/bill_cnt dish_90003759_bill_rate,
        d_90003760_cnt/bill_cnt dish_90003760_bill_rate,
        d_90004071_cnt/bill_cnt dish_90004071_bill_rate,
        d_90004265_cnt/bill_cnt dish_90004265_bill_rate,
        d_90004268_cnt/bill_cnt dish_90004268_bill_rate,
        d_90004636_cnt/bill_cnt dish_90004636_bill_rate,
        d_90005012_cnt/bill_cnt dish_90005012_bill_rate,
        d_90005017_cnt/bill_cnt dish_90005017_bill_rate,
        d_90005053_cnt/bill_cnt dish_90005053_bill_rate,
        d_90005054_cnt/bill_cnt dish_90005054_bill_rate,
        d_90005132_cnt/bill_cnt dish_90005132_bill_rate,
        d_90005133_cnt/bill_cnt dish_90005133_bill_rate,
        d_90005311_cnt/bill_cnt dish_90005311_bill_rate,
        d_90005314_cnt/bill_cnt dish_90005314_bill_rate,
        d_90005324_cnt/bill_cnt dish_90005324_bill_rate,
        d_90005325_cnt/bill_cnt dish_90005325_bill_rate,
        d_90005326_cnt/bill_cnt dish_90005326_bill_rate,
        d_90005328_cnt/bill_cnt dish_90005328_bill_rate,
        d_90005509_cnt/bill_cnt dish_90005509_bill_rate,
        d_90005510_cnt/bill_cnt dish_90005510_bill_rate,
        d_90005737_cnt/bill_cnt dish_90005737_bill_rate,
        d_90005846_cnt/bill_cnt dish_90005846_bill_rate,
        d_90005875_cnt/bill_cnt dish_90005875_bill_rate,
        d_90005876_cnt/bill_cnt dish_90005876_bill_rate,
        d_90005882_cnt/bill_cnt dish_90005882_bill_rate,
        d_90006066_cnt/bill_cnt dish_90006066_bill_rate,
        d_90006069_cnt/bill_cnt dish_90006069_bill_rate,
        d_90006149_cnt/bill_cnt dish_90006149_bill_rate,
        d_90006183_cnt/bill_cnt dish_90006183_bill_rate,
        d_90006236_cnt/bill_cnt dish_90006236_bill_rate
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
'd_0', dish_03010063_bill_rate,
'd_1', dish_09020436_bill_rate,
'd_2', dish_09020442_bill_rate,
'd_3', dish_09030021_bill_rate,
'd_4', dish_09030029_bill_rate,
'd_5', dish_09030031_bill_rate,
'd_6', dish_09030035_bill_rate,
'd_7', dish_09030065_bill_rate,
'd_8', dish_09030075_bill_rate,
'd_9', dish_09030101_bill_rate,
'd_10', dish_09030113_bill_rate,
'd_11', dish_09030119_bill_rate,
'd_12', dish_09030143_bill_rate,
'd_13', dish_09030176_bill_rate,
'd_14', dish_09030442_bill_rate,
'd_15', dish_09030456_bill_rate,
'd_16', dish_09030459_bill_rate,
'd_17', dish_09030469_bill_rate,
'd_18', dish_09030482_bill_rate,
'd_19', dish_09040069_bill_rate,
'd_20', dish_09050035_bill_rate,
'd_21', dish_70000648_bill_rate,
'd_22', dish_70001140_bill_rate,
'd_23', dish_70001475_bill_rate,
'd_24', dish_70001476_bill_rate,
'd_25', dish_70003012_bill_rate,
'd_26', dish_90000261_bill_rate,
'd_27', dish_90001429_bill_rate,
'd_28', dish_90001591_bill_rate,
'd_29', dish_90001883_bill_rate,
'd_30', dish_90001900_bill_rate,
'd_31', dish_90002140_bill_rate,
'd_32', dish_90002442_bill_rate,
'd_33', dish_90003452_bill_rate,
'd_34', dish_90003728_bill_rate,
'd_35', dish_90003739_bill_rate,
'd_36', dish_90003741_bill_rate,
'd_37', dish_90003742_bill_rate,
'd_38', dish_90003743_bill_rate,
'd_39', dish_90003744_bill_rate,
'd_40', dish_90003745_bill_rate,
'd_41', dish_90003746_bill_rate,
'd_42', dish_90003748_bill_rate,
'd_43', dish_90003749_bill_rate,
'd_44', dish_90003750_bill_rate,
'd_45', dish_90003751_bill_rate,
'd_46', dish_90003752_bill_rate,
'd_47', dish_90003753_bill_rate,
'd_48', dish_90003758_bill_rate,
'd_49', dish_90003759_bill_rate,
'd_50', dish_90003760_bill_rate,
'd_51', dish_90004071_bill_rate,
'd_52', dish_90004265_bill_rate,
'd_53', dish_90004268_bill_rate,
'd_54', dish_90004636_bill_rate,
'd_55', dish_90005012_bill_rate,
'd_56', dish_90005017_bill_rate,
'd_57', dish_90005053_bill_rate,
'd_58', dish_90005054_bill_rate,
'd_59', dish_90005132_bill_rate,
'd_60', dish_90005133_bill_rate,
'd_61', dish_90005311_bill_rate,
'd_62', dish_90005314_bill_rate,
'd_63', dish_90005324_bill_rate,
'd_64', dish_90005325_bill_rate,
'd_65', dish_90005326_bill_rate,
'd_66', dish_90005328_bill_rate,
'd_67', dish_90005509_bill_rate,
'd_68', dish_90005510_bill_rate,
'd_69', dish_90005737_bill_rate,
'd_70', dish_90005846_bill_rate,
'd_71', dish_90005875_bill_rate,
'd_72', dish_90005876_bill_rate,
'd_73', dish_90005882_bill_rate,
'd_74', dish_90006066_bill_rate,
'd_75', dish_90006069_bill_rate,
'd_76', dish_90006149_bill_rate,
'd_77', dish_90006183_bill_rate,
'd_78', dish_90006236_bill_rate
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