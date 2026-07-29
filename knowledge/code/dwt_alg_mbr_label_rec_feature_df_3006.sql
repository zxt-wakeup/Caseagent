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
        d_14090044_cnt/bill_cnt dish_14090044_bill_rate,
        d_70000553_cnt/bill_cnt dish_70000553_bill_rate,
        d_90001053_cnt/bill_cnt dish_90001053_bill_rate,
        d_90001201_cnt/bill_cnt dish_90001201_bill_rate,
        d_90001280_cnt/bill_cnt dish_90001280_bill_rate,
        d_90002016_cnt/bill_cnt dish_90002016_bill_rate,
        d_90002132_cnt/bill_cnt dish_90002132_bill_rate,
        d_90002134_cnt/bill_cnt dish_90002134_bill_rate,
        d_90002135_cnt/bill_cnt dish_90002135_bill_rate,
        d_90002161_cnt/bill_cnt dish_90002161_bill_rate,
        d_90002171_cnt/bill_cnt dish_90002171_bill_rate,
        d_90002936_cnt/bill_cnt dish_90002936_bill_rate,
        d_90003213_cnt/bill_cnt dish_90003213_bill_rate,
        d_90003262_cnt/bill_cnt dish_90003262_bill_rate,
        d_90003454_cnt/bill_cnt dish_90003454_bill_rate,
        d_90003548_cnt/bill_cnt dish_90003548_bill_rate,
        d_90003682_cnt/bill_cnt dish_90003682_bill_rate,
        d_90003719_cnt/bill_cnt dish_90003719_bill_rate,
        d_90003781_cnt/bill_cnt dish_90003781_bill_rate,
        d_90003806_cnt/bill_cnt dish_90003806_bill_rate,
        d_90003808_cnt/bill_cnt dish_90003808_bill_rate,
        d_90003848_cnt/bill_cnt dish_90003848_bill_rate,
        d_90003898_cnt/bill_cnt dish_90003898_bill_rate,
        d_90004048_cnt/bill_cnt dish_90004048_bill_rate,
        d_90004094_cnt/bill_cnt dish_90004094_bill_rate,
        d_90004196_cnt/bill_cnt dish_90004196_bill_rate,
        d_90004197_cnt/bill_cnt dish_90004197_bill_rate,
        d_90004198_cnt/bill_cnt dish_90004198_bill_rate,
        d_90004201_cnt/bill_cnt dish_90004201_bill_rate,
        d_90004329_cnt/bill_cnt dish_90004329_bill_rate,
        d_90004489_cnt/bill_cnt dish_90004489_bill_rate,
        d_90004491_cnt/bill_cnt dish_90004491_bill_rate,
        d_90004544_cnt/bill_cnt dish_90004544_bill_rate,
        d_90004771_cnt/bill_cnt dish_90004771_bill_rate,
        d_90004826_cnt/bill_cnt dish_90004826_bill_rate,
        d_90004859_cnt/bill_cnt dish_90004859_bill_rate,
        d_90004867_cnt/bill_cnt dish_90004867_bill_rate,
        d_90004868_cnt/bill_cnt dish_90004868_bill_rate,
        d_90004879_cnt/bill_cnt dish_90004879_bill_rate,
        d_90004903_cnt/bill_cnt dish_90004903_bill_rate,
        d_90004959_cnt/bill_cnt dish_90004959_bill_rate,
        d_90004961_cnt/bill_cnt dish_90004961_bill_rate,
        d_90004980_cnt/bill_cnt dish_90004980_bill_rate,
        d_90005087_cnt/bill_cnt dish_90005087_bill_rate,
        d_90005097_cnt/bill_cnt dish_90005097_bill_rate,
        d_90005190_cnt/bill_cnt dish_90005190_bill_rate,
        d_90005191_cnt/bill_cnt dish_90005191_bill_rate,
        d_90005259_cnt/bill_cnt dish_90005259_bill_rate,
        d_90005304_cnt/bill_cnt dish_90005304_bill_rate,
        d_90005305_cnt/bill_cnt dish_90005305_bill_rate,
        d_90005307_cnt/bill_cnt dish_90005307_bill_rate,
        d_90005315_cnt/bill_cnt dish_90005315_bill_rate,
        d_90005316_cnt/bill_cnt dish_90005316_bill_rate,
        d_90005317_cnt/bill_cnt dish_90005317_bill_rate,
        d_90005322_cnt/bill_cnt dish_90005322_bill_rate,
        d_90005405_cnt/bill_cnt dish_90005405_bill_rate,
        d_90005447_cnt/bill_cnt dish_90005447_bill_rate,
        d_90005479_cnt/bill_cnt dish_90005479_bill_rate,
        d_90005630_cnt/bill_cnt dish_90005630_bill_rate,
        d_90005680_cnt/bill_cnt dish_90005680_bill_rate,
        d_90005688_cnt/bill_cnt dish_90005688_bill_rate,
        d_90005709_cnt/bill_cnt dish_90005709_bill_rate,
        d_90005736_cnt/bill_cnt dish_90005736_bill_rate,
        d_90005800_cnt/bill_cnt dish_90005800_bill_rate,
        d_90005816_cnt/bill_cnt dish_90005816_bill_rate,
        d_90005818_cnt/bill_cnt dish_90005818_bill_rate,
        d_90005825_cnt/bill_cnt dish_90005825_bill_rate,
        d_90005851_cnt/bill_cnt dish_90005851_bill_rate,
        d_90006163_cnt/bill_cnt dish_90006163_bill_rate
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
        'd_14090044', dish_14090044_bill_rate,
'd_70000553', dish_70000553_bill_rate,
'd_90001053', dish_90001053_bill_rate,
'd_90001201', dish_90001201_bill_rate,
'd_90001280', dish_90001280_bill_rate,
'd_90002016', dish_90002016_bill_rate,
'd_90002132', dish_90002132_bill_rate,
'd_90002134', dish_90002134_bill_rate,
'd_90002135', dish_90002135_bill_rate,
'd_90002161', dish_90002161_bill_rate,
'd_90002171', dish_90002171_bill_rate,
'd_90002936', dish_90002936_bill_rate,
'd_90003213', dish_90003213_bill_rate,
'd_90003262', dish_90003262_bill_rate,
'd_90003454', dish_90003454_bill_rate,
'd_90003548', dish_90003548_bill_rate,
'd_90003682', dish_90003682_bill_rate,
'd_90003719', dish_90003719_bill_rate,
'd_90003781', dish_90003781_bill_rate,
'd_90003806', dish_90003806_bill_rate,
'd_90003808', dish_90003808_bill_rate,
'd_90003848', dish_90003848_bill_rate,
'd_90003898', dish_90003898_bill_rate,
'd_90004048', dish_90004048_bill_rate,
'd_90004094', dish_90004094_bill_rate,
'd_90004196', dish_90004196_bill_rate,
'd_90004197', dish_90004197_bill_rate,
'd_90004198', dish_90004198_bill_rate,
'd_90004201', dish_90004201_bill_rate,
'd_90004329', dish_90004329_bill_rate,
'd_90004489', dish_90004489_bill_rate,
'd_90004491', dish_90004491_bill_rate,
'd_90004544', dish_90004544_bill_rate,
'd_90004771', dish_90004771_bill_rate,
'd_90004826', dish_90004826_bill_rate,
'd_90004859', dish_90004859_bill_rate,
'd_90004867', dish_90004867_bill_rate,
'd_90004868', dish_90004868_bill_rate,
'd_90004879', dish_90004879_bill_rate,
'd_90004903', dish_90004903_bill_rate,
'd_90004959', dish_90004959_bill_rate,
'd_90004961', dish_90004961_bill_rate,
'd_90004980', dish_90004980_bill_rate,
'd_90005087', dish_90005087_bill_rate,
'd_90005097', dish_90005097_bill_rate,
'd_90005190', dish_90005190_bill_rate,
'd_90005191', dish_90005191_bill_rate,
'd_90005259', dish_90005259_bill_rate,
'd_90005304', dish_90005304_bill_rate,
'd_90005305', dish_90005305_bill_rate,
'd_90005307', dish_90005307_bill_rate,
'd_90005315', dish_90005315_bill_rate,
'd_90005316', dish_90005316_bill_rate,
'd_90005317', dish_90005317_bill_rate,
'd_90005322', dish_90005322_bill_rate,
'd_90005405', dish_90005405_bill_rate,
'd_90005447', dish_90005447_bill_rate,
'd_90005479', dish_90005479_bill_rate,
'd_90005630', dish_90005630_bill_rate,
'd_90005680', dish_90005680_bill_rate,
'd_90005688', dish_90005688_bill_rate,
'd_90005709', dish_90005709_bill_rate,
'd_90005736', dish_90005736_bill_rate,
'd_90005800', dish_90005800_bill_rate,
'd_90005816', dish_90005816_bill_rate,
'd_90005818', dish_90005818_bill_rate,
'd_90005825', dish_90005825_bill_rate,
'd_90005851', dish_90005851_bill_rate,
'd_90006163', dish_90006163_bill_rate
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
        d_14090044_cnt/bill_cnt dish_14090044_bill_rate,
        d_70000553_cnt/bill_cnt dish_70000553_bill_rate,
        d_90001053_cnt/bill_cnt dish_90001053_bill_rate,
        d_90001201_cnt/bill_cnt dish_90001201_bill_rate,
        d_90001280_cnt/bill_cnt dish_90001280_bill_rate,
        d_90002016_cnt/bill_cnt dish_90002016_bill_rate,
        d_90002132_cnt/bill_cnt dish_90002132_bill_rate,
        d_90002134_cnt/bill_cnt dish_90002134_bill_rate,
        d_90002135_cnt/bill_cnt dish_90002135_bill_rate,
        d_90002161_cnt/bill_cnt dish_90002161_bill_rate,
        d_90002171_cnt/bill_cnt dish_90002171_bill_rate,
        d_90002936_cnt/bill_cnt dish_90002936_bill_rate,
        d_90003213_cnt/bill_cnt dish_90003213_bill_rate,
        d_90003262_cnt/bill_cnt dish_90003262_bill_rate,
        d_90003454_cnt/bill_cnt dish_90003454_bill_rate,
        d_90003548_cnt/bill_cnt dish_90003548_bill_rate,
        d_90003682_cnt/bill_cnt dish_90003682_bill_rate,
        d_90003719_cnt/bill_cnt dish_90003719_bill_rate,
        d_90003781_cnt/bill_cnt dish_90003781_bill_rate,
        d_90003806_cnt/bill_cnt dish_90003806_bill_rate,
        d_90003808_cnt/bill_cnt dish_90003808_bill_rate,
        d_90003848_cnt/bill_cnt dish_90003848_bill_rate,
        d_90003898_cnt/bill_cnt dish_90003898_bill_rate,
        d_90004048_cnt/bill_cnt dish_90004048_bill_rate,
        d_90004094_cnt/bill_cnt dish_90004094_bill_rate,
        d_90004196_cnt/bill_cnt dish_90004196_bill_rate,
        d_90004197_cnt/bill_cnt dish_90004197_bill_rate,
        d_90004198_cnt/bill_cnt dish_90004198_bill_rate,
        d_90004201_cnt/bill_cnt dish_90004201_bill_rate,
        d_90004329_cnt/bill_cnt dish_90004329_bill_rate,
        d_90004489_cnt/bill_cnt dish_90004489_bill_rate,
        d_90004491_cnt/bill_cnt dish_90004491_bill_rate,
        d_90004544_cnt/bill_cnt dish_90004544_bill_rate,
        d_90004771_cnt/bill_cnt dish_90004771_bill_rate,
        d_90004826_cnt/bill_cnt dish_90004826_bill_rate,
        d_90004859_cnt/bill_cnt dish_90004859_bill_rate,
        d_90004867_cnt/bill_cnt dish_90004867_bill_rate,
        d_90004868_cnt/bill_cnt dish_90004868_bill_rate,
        d_90004879_cnt/bill_cnt dish_90004879_bill_rate,
        d_90004903_cnt/bill_cnt dish_90004903_bill_rate,
        d_90004959_cnt/bill_cnt dish_90004959_bill_rate,
        d_90004961_cnt/bill_cnt dish_90004961_bill_rate,
        d_90004980_cnt/bill_cnt dish_90004980_bill_rate,
        d_90005087_cnt/bill_cnt dish_90005087_bill_rate,
        d_90005097_cnt/bill_cnt dish_90005097_bill_rate,
        d_90005190_cnt/bill_cnt dish_90005190_bill_rate,
        d_90005191_cnt/bill_cnt dish_90005191_bill_rate,
        d_90005259_cnt/bill_cnt dish_90005259_bill_rate,
        d_90005304_cnt/bill_cnt dish_90005304_bill_rate,
        d_90005305_cnt/bill_cnt dish_90005305_bill_rate,
        d_90005307_cnt/bill_cnt dish_90005307_bill_rate,
        d_90005315_cnt/bill_cnt dish_90005315_bill_rate,
        d_90005316_cnt/bill_cnt dish_90005316_bill_rate,
        d_90005317_cnt/bill_cnt dish_90005317_bill_rate,
        d_90005322_cnt/bill_cnt dish_90005322_bill_rate,
        d_90005405_cnt/bill_cnt dish_90005405_bill_rate,
        d_90005447_cnt/bill_cnt dish_90005447_bill_rate,
        d_90005479_cnt/bill_cnt dish_90005479_bill_rate,
        d_90005630_cnt/bill_cnt dish_90005630_bill_rate,
        d_90005680_cnt/bill_cnt dish_90005680_bill_rate,
        d_90005688_cnt/bill_cnt dish_90005688_bill_rate,
        d_90005709_cnt/bill_cnt dish_90005709_bill_rate,
        d_90005736_cnt/bill_cnt dish_90005736_bill_rate,
        d_90005800_cnt/bill_cnt dish_90005800_bill_rate,
        d_90005816_cnt/bill_cnt dish_90005816_bill_rate,
        d_90005818_cnt/bill_cnt dish_90005818_bill_rate,
        d_90005825_cnt/bill_cnt dish_90005825_bill_rate,
        d_90005851_cnt/bill_cnt dish_90005851_bill_rate,
        d_90006163_cnt/bill_cnt dish_90006163_bill_rate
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
'd_14090044', dish_14090044_bill_rate,
'd_70000553', dish_70000553_bill_rate,
'd_90001053', dish_90001053_bill_rate,
'd_90001201', dish_90001201_bill_rate,
'd_90001280', dish_90001280_bill_rate,
'd_90002016', dish_90002016_bill_rate,
'd_90002132', dish_90002132_bill_rate,
'd_90002134', dish_90002134_bill_rate,
'd_90002135', dish_90002135_bill_rate,
'd_90002161', dish_90002161_bill_rate,
'd_90002171', dish_90002171_bill_rate,
'd_90002936', dish_90002936_bill_rate,
'd_90003213', dish_90003213_bill_rate,
'd_90003262', dish_90003262_bill_rate,
'd_90003454', dish_90003454_bill_rate,
'd_90003548', dish_90003548_bill_rate,
'd_90003682', dish_90003682_bill_rate,
'd_90003719', dish_90003719_bill_rate,
'd_90003781', dish_90003781_bill_rate,
'd_90003806', dish_90003806_bill_rate,
'd_90003808', dish_90003808_bill_rate,
'd_90003848', dish_90003848_bill_rate,
'd_90003898', dish_90003898_bill_rate,
'd_90004048', dish_90004048_bill_rate,
'd_90004094', dish_90004094_bill_rate,
'd_90004196', dish_90004196_bill_rate,
'd_90004197', dish_90004197_bill_rate,
'd_90004198', dish_90004198_bill_rate,
'd_90004201', dish_90004201_bill_rate,
'd_90004329', dish_90004329_bill_rate,
'd_90004489', dish_90004489_bill_rate,
'd_90004491', dish_90004491_bill_rate,
'd_90004544', dish_90004544_bill_rate,
'd_90004771', dish_90004771_bill_rate,
'd_90004826', dish_90004826_bill_rate,
'd_90004859', dish_90004859_bill_rate,
'd_90004867', dish_90004867_bill_rate,
'd_90004868', dish_90004868_bill_rate,
'd_90004879', dish_90004879_bill_rate,
'd_90004903', dish_90004903_bill_rate,
'd_90004959', dish_90004959_bill_rate,
'd_90004961', dish_90004961_bill_rate,
'd_90004980', dish_90004980_bill_rate,
'd_90005087', dish_90005087_bill_rate,
'd_90005097', dish_90005097_bill_rate,
'd_90005190', dish_90005190_bill_rate,
'd_90005191', dish_90005191_bill_rate,
'd_90005259', dish_90005259_bill_rate,
'd_90005304', dish_90005304_bill_rate,
'd_90005305', dish_90005305_bill_rate,
'd_90005307', dish_90005307_bill_rate,
'd_90005315', dish_90005315_bill_rate,
'd_90005316', dish_90005316_bill_rate,
'd_90005317', dish_90005317_bill_rate,
'd_90005322', dish_90005322_bill_rate,
'd_90005405', dish_90005405_bill_rate,
'd_90005447', dish_90005447_bill_rate,
'd_90005479', dish_90005479_bill_rate,
'd_90005630', dish_90005630_bill_rate,
'd_90005680', dish_90005680_bill_rate,
'd_90005688', dish_90005688_bill_rate,
'd_90005709', dish_90005709_bill_rate,
'd_90005736', dish_90005736_bill_rate,
'd_90005800', dish_90005800_bill_rate,
'd_90005816', dish_90005816_bill_rate,
'd_90005818', dish_90005818_bill_rate,
'd_90005825', dish_90005825_bill_rate,
'd_90005851', dish_90005851_bill_rate,
'd_90006163', dish_90006163_bill_rate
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