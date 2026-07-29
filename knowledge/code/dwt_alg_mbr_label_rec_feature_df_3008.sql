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
        'd_03010063', dish_03010063_bill_rate,
'd_09020436', dish_09020436_bill_rate,
'd_09020442', dish_09020442_bill_rate,
'd_09030021', dish_09030021_bill_rate,
'd_09030029', dish_09030029_bill_rate,
'd_09030031', dish_09030031_bill_rate,
'd_09030035', dish_09030035_bill_rate,
'd_09030065', dish_09030065_bill_rate,
'd_09030075', dish_09030075_bill_rate,
'd_09030101', dish_09030101_bill_rate,
'd_09030113', dish_09030113_bill_rate,
'd_09030119', dish_09030119_bill_rate,
'd_09030143', dish_09030143_bill_rate,
'd_09030176', dish_09030176_bill_rate,
'd_09030442', dish_09030442_bill_rate,
'd_09030456', dish_09030456_bill_rate,
'd_09030459', dish_09030459_bill_rate,
'd_09030469', dish_09030469_bill_rate,
'd_09030482', dish_09030482_bill_rate,
'd_09040069', dish_09040069_bill_rate,
'd_09050035', dish_09050035_bill_rate,
'd_70000648', dish_70000648_bill_rate,
'd_70001140', dish_70001140_bill_rate,
'd_70001475', dish_70001475_bill_rate,
'd_70001476', dish_70001476_bill_rate,
'd_70003012', dish_70003012_bill_rate,
'd_90000261', dish_90000261_bill_rate,
'd_90001429', dish_90001429_bill_rate,
'd_90001591', dish_90001591_bill_rate,
'd_90001883', dish_90001883_bill_rate,
'd_90001900', dish_90001900_bill_rate,
'd_90002140', dish_90002140_bill_rate,
'd_90002442', dish_90002442_bill_rate,
'd_90003452', dish_90003452_bill_rate,
'd_90003728', dish_90003728_bill_rate,
'd_90003739', dish_90003739_bill_rate,
'd_90003741', dish_90003741_bill_rate,
'd_90003742', dish_90003742_bill_rate,
'd_90003743', dish_90003743_bill_rate,
'd_90003744', dish_90003744_bill_rate,
'd_90003745', dish_90003745_bill_rate,
'd_90003746', dish_90003746_bill_rate,
'd_90003748', dish_90003748_bill_rate,
'd_90003749', dish_90003749_bill_rate,
'd_90003750', dish_90003750_bill_rate,
'd_90003751', dish_90003751_bill_rate,
'd_90003752', dish_90003752_bill_rate,
'd_90003753', dish_90003753_bill_rate,
'd_90003758', dish_90003758_bill_rate,
'd_90003759', dish_90003759_bill_rate,
'd_90003760', dish_90003760_bill_rate,
'd_90004071', dish_90004071_bill_rate,
'd_90004265', dish_90004265_bill_rate,
'd_90004268', dish_90004268_bill_rate,
'd_90004636', dish_90004636_bill_rate,
'd_90005012', dish_90005012_bill_rate,
'd_90005017', dish_90005017_bill_rate,
'd_90005053', dish_90005053_bill_rate,
'd_90005054', dish_90005054_bill_rate,
'd_90005132', dish_90005132_bill_rate,
'd_90005133', dish_90005133_bill_rate,
'd_90005311', dish_90005311_bill_rate,
'd_90005314', dish_90005314_bill_rate,
'd_90005324', dish_90005324_bill_rate,
'd_90005325', dish_90005325_bill_rate,
'd_90005326', dish_90005326_bill_rate,
'd_90005328', dish_90005328_bill_rate,
'd_90005509', dish_90005509_bill_rate,
'd_90005510', dish_90005510_bill_rate,
'd_90005737', dish_90005737_bill_rate,
'd_90005846', dish_90005846_bill_rate,
'd_90005875', dish_90005875_bill_rate,
'd_90005876', dish_90005876_bill_rate,
'd_90005882', dish_90005882_bill_rate,
'd_90006066', dish_90006066_bill_rate,
'd_90006069', dish_90006069_bill_rate,
'd_90006149', dish_90006149_bill_rate,
'd_90006183', dish_90006183_bill_rate,
'd_90006236', dish_90006236_bill_rate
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
'd_03010063', dish_03010063_bill_rate,
'd_09020436', dish_09020436_bill_rate,
'd_09020442', dish_09020442_bill_rate,
'd_09030021', dish_09030021_bill_rate,
'd_09030029', dish_09030029_bill_rate,
'd_09030031', dish_09030031_bill_rate,
'd_09030035', dish_09030035_bill_rate,
'd_09030065', dish_09030065_bill_rate,
'd_09030075', dish_09030075_bill_rate,
'd_09030101', dish_09030101_bill_rate,
'd_09030113', dish_09030113_bill_rate,
'd_09030119', dish_09030119_bill_rate,
'd_09030143', dish_09030143_bill_rate,
'd_09030176', dish_09030176_bill_rate,
'd_09030442', dish_09030442_bill_rate,
'd_09030456', dish_09030456_bill_rate,
'd_09030459', dish_09030459_bill_rate,
'd_09030469', dish_09030469_bill_rate,
'd_09030482', dish_09030482_bill_rate,
'd_09040069', dish_09040069_bill_rate,
'd_09050035', dish_09050035_bill_rate,
'd_70000648', dish_70000648_bill_rate,
'd_70001140', dish_70001140_bill_rate,
'd_70001475', dish_70001475_bill_rate,
'd_70001476', dish_70001476_bill_rate,
'd_70003012', dish_70003012_bill_rate,
'd_90000261', dish_90000261_bill_rate,
'd_90001429', dish_90001429_bill_rate,
'd_90001591', dish_90001591_bill_rate,
'd_90001883', dish_90001883_bill_rate,
'd_90001900', dish_90001900_bill_rate,
'd_90002140', dish_90002140_bill_rate,
'd_90002442', dish_90002442_bill_rate,
'd_90003452', dish_90003452_bill_rate,
'd_90003728', dish_90003728_bill_rate,
'd_90003739', dish_90003739_bill_rate,
'd_90003741', dish_90003741_bill_rate,
'd_90003742', dish_90003742_bill_rate,
'd_90003743', dish_90003743_bill_rate,
'd_90003744', dish_90003744_bill_rate,
'd_90003745', dish_90003745_bill_rate,
'd_90003746', dish_90003746_bill_rate,
'd_90003748', dish_90003748_bill_rate,
'd_90003749', dish_90003749_bill_rate,
'd_90003750', dish_90003750_bill_rate,
'd_90003751', dish_90003751_bill_rate,
'd_90003752', dish_90003752_bill_rate,
'd_90003753', dish_90003753_bill_rate,
'd_90003758', dish_90003758_bill_rate,
'd_90003759', dish_90003759_bill_rate,
'd_90003760', dish_90003760_bill_rate,
'd_90004071', dish_90004071_bill_rate,
'd_90004265', dish_90004265_bill_rate,
'd_90004268', dish_90004268_bill_rate,
'd_90004636', dish_90004636_bill_rate,
'd_90005012', dish_90005012_bill_rate,
'd_90005017', dish_90005017_bill_rate,
'd_90005053', dish_90005053_bill_rate,
'd_90005054', dish_90005054_bill_rate,
'd_90005132', dish_90005132_bill_rate,
'd_90005133', dish_90005133_bill_rate,
'd_90005311', dish_90005311_bill_rate,
'd_90005314', dish_90005314_bill_rate,
'd_90005324', dish_90005324_bill_rate,
'd_90005325', dish_90005325_bill_rate,
'd_90005326', dish_90005326_bill_rate,
'd_90005328', dish_90005328_bill_rate,
'd_90005509', dish_90005509_bill_rate,
'd_90005510', dish_90005510_bill_rate,
'd_90005737', dish_90005737_bill_rate,
'd_90005846', dish_90005846_bill_rate,
'd_90005875', dish_90005875_bill_rate,
'd_90005876', dish_90005876_bill_rate,
'd_90005882', dish_90005882_bill_rate,
'd_90006066', dish_90006066_bill_rate,
'd_90006069', dish_90006069_bill_rate,
'd_90006149', dish_90006149_bill_rate,
'd_90006183', dish_90006183_bill_rate,
'd_90006236', dish_90006236_bill_rate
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