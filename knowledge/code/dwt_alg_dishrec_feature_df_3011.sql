--@exclude_input=alg_prd.ads_alg_user_profile
--@exclude_input=alg_prd.ads_alg_dish_recommend_df
--@exclude_output=alg_prd.dwt_alg_dishrec_feature_df
--odps sql 
--********************************************************************--
--创建时间:2025-09-10 11:08:49
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE alg_prd.dwt_alg_dishrec_feature_df PARTITION(ds='${bizdate}', data_type='train', mbr_label=${dish_category_code})
WITH base as (
    select 
        t1.pos_store_id,t1.bill_no,t1.dish_code show_dish_code,t1.mbr_id,t1.label_id,t1.ts,if(t2.mbr_id is NOT NULL,1,0) as is_click
    from (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,ts   
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >= '20250615' and label_id='${dish_category_code}' 
            and nvl(bill_no,'')!='' and nvl(pos_store_id,'')!='' and nvl(dish_code,'')!='' and nvl(mbr_id,'')!=''
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,ts 
    )t1
    left join (
        SELECT pos_store_id,bill_no,dish_code,mbr_id
        FROM edw_prd.dwd_trd_order_di
        WHERE ds >= '20250615'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id
    )t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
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
        d_10020005_cnt/bill_cnt dish_10020005_bill_rate,
        d_10020007_cnt/bill_cnt dish_10020007_bill_rate,
        d_10020009_cnt/bill_cnt dish_10020009_bill_rate,
        d_10020017_cnt/bill_cnt dish_10020017_bill_rate,
        d_10030017_cnt/bill_cnt dish_10030017_bill_rate,
        d_10030091_cnt/bill_cnt dish_10030091_bill_rate,
        d_10030093_cnt/bill_cnt dish_10030093_bill_rate,
        d_10030097_cnt/bill_cnt dish_10030097_bill_rate,
        d_10030191_cnt/bill_cnt dish_10030191_bill_rate,
        d_10030242_cnt/bill_cnt dish_10030242_bill_rate,
        d_10090020_cnt/bill_cnt dish_10090020_bill_rate,
        d_10090023_cnt/bill_cnt dish_10090023_bill_rate,
        d_10090024_cnt/bill_cnt dish_10090024_bill_rate,
        d_70000825_cnt/bill_cnt dish_70000825_bill_rate,
        d_70001150_cnt/bill_cnt dish_70001150_bill_rate,
        d_70001226_cnt/bill_cnt dish_70001226_bill_rate,
        d_70002523_cnt/bill_cnt dish_70002523_bill_rate,
        d_70002898_cnt/bill_cnt dish_70002898_bill_rate,
        d_90000175_cnt/bill_cnt dish_90000175_bill_rate,
        d_90003056_cnt/bill_cnt dish_90003056_bill_rate,
        d_90003324_cnt/bill_cnt dish_90003324_bill_rate,
        d_90003543_cnt/bill_cnt dish_90003543_bill_rate,
        d_90003656_cnt/bill_cnt dish_90003656_bill_rate,
        d_90003967_cnt/bill_cnt dish_90003967_bill_rate,
        d_90004335_cnt/bill_cnt dish_90004335_bill_rate,
        d_90004825_cnt/bill_cnt dish_90004825_bill_rate,
        d_90004975_cnt/bill_cnt dish_90004975_bill_rate,
        d_90005057_cnt/bill_cnt dish_90005057_bill_rate,
        d_90005064_cnt/bill_cnt dish_90005064_bill_rate,
        d_90005109_cnt/bill_cnt dish_90005109_bill_rate,
        d_90005157_cnt/bill_cnt dish_90005157_bill_rate,
        d_90005496_cnt/bill_cnt dish_90005496_bill_rate,
        d_90005628_cnt/bill_cnt dish_90005628_bill_rate,
        d_90005665_cnt/bill_cnt dish_90005665_bill_rate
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
),
history_feature as (
    select mbr_id mbr_id_t3,
        dish_code_list his_dish_list 
    from alg_prd.ads_alg_dish_recommend_base_data_history_agg_df
    where ds='${bizdate}' and mbr_label=${dish_category_code}
)
 
SELECT 
  show_dish_code,
  mbr_id,
  if(instr(his_dish_list, show_dish_code) > 0,1,0) target_in_hist,
  is_click,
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
  nvl(his_dish_list,'0') his_dish_list,
  TO_JSON(
    NAMED_STRUCT(
'd_10020005', dish_10020005_bill_rate,
'd_10020007', dish_10020007_bill_rate,
'd_10020009', dish_10020009_bill_rate,
'd_10020017', dish_10020017_bill_rate,
'd_10030017', dish_10030017_bill_rate,
'd_10030091', dish_10030091_bill_rate,
'd_10030093', dish_10030093_bill_rate,
'd_10030097', dish_10030097_bill_rate,
'd_10030191', dish_10030191_bill_rate,
'd_10030242', dish_10030242_bill_rate,
'd_10090020', dish_10090020_bill_rate,
'd_10090023', dish_10090023_bill_rate,
'd_10090024', dish_10090024_bill_rate,
'd_70000825', dish_70000825_bill_rate,
'd_70001150', dish_70001150_bill_rate,
'd_70001226', dish_70001226_bill_rate,
'd_70002523', dish_70002523_bill_rate,
'd_70002898', dish_70002898_bill_rate,
'd_90000175', dish_90000175_bill_rate,
'd_90003056', dish_90003056_bill_rate,
'd_90003324', dish_90003324_bill_rate,
'd_90003543', dish_90003543_bill_rate,
'd_90003656', dish_90003656_bill_rate,
'd_90003967', dish_90003967_bill_rate,
'd_90004335', dish_90004335_bill_rate,
'd_90004825', dish_90004825_bill_rate,
'd_90004975', dish_90004975_bill_rate,
'd_90005057', dish_90005057_bill_rate,
'd_90005064', dish_90005064_bill_rate,
'd_90005109', dish_90005109_bill_rate,
'd_90005157', dish_90005157_bill_rate,
'd_90005496', dish_90005496_bill_rate,
'd_90005628', dish_90005628_bill_rate,
'd_90005665', dish_90005665_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3;


INSERT OVERWRITE alg_prd.dwt_alg_dishrec_feature_df PARTITION(ds='${bizdate}', data_type='predict', mbr_label=${dish_category_code})
WITH user as (
    SELECT mbr_id
    FROM alg_prd.ads_alg_mbr_label_rec_df
    WHERE ds='${bizdate}' and dish_label='${dish_category_code}'
),
base as (
    SELECT 
        a.mbr_id,'' as show_dish_code,0 is_click,1 flg
    FROM 
    user a
    INNER JOIN (
        select mbr_id
        FROM 
            edw_prd.dwd_trd_order_di
        WHERE ds=MAX_PT('edw_prd.dwd_trd_order_di')
        GROUP BY mbr_id 
    )b ON a.mbr_id=b.mbr_id

    UNION 

    SELECT 
        a.mbr_id,'' as show_dish_code,0 is_click,1 flg
    FROM 
    user a
    LEFT ANTI JOIN (
        SELECT mbr_id
        FROM 
        alg_prd.dwt_alg_dishrec_feature_df
        WHERE ds>='${t_7}' and data_type='predict' and mbr_label=${dish_category_code}
        GROUP BY mbr_id
    )b ON a.mbr_id=b.mbr_id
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
        d_10020005_cnt/bill_cnt dish_10020005_bill_rate,
        d_10020007_cnt/bill_cnt dish_10020007_bill_rate,
        d_10020009_cnt/bill_cnt dish_10020009_bill_rate,
        d_10020017_cnt/bill_cnt dish_10020017_bill_rate,
        d_10030017_cnt/bill_cnt dish_10030017_bill_rate,
        d_10030091_cnt/bill_cnt dish_10030091_bill_rate,
        d_10030093_cnt/bill_cnt dish_10030093_bill_rate,
        d_10030097_cnt/bill_cnt dish_10030097_bill_rate,
        d_10030191_cnt/bill_cnt dish_10030191_bill_rate,
        d_10030242_cnt/bill_cnt dish_10030242_bill_rate,
        d_10090020_cnt/bill_cnt dish_10090020_bill_rate,
        d_10090023_cnt/bill_cnt dish_10090023_bill_rate,
        d_10090024_cnt/bill_cnt dish_10090024_bill_rate,
        d_70000825_cnt/bill_cnt dish_70000825_bill_rate,
        d_70001150_cnt/bill_cnt dish_70001150_bill_rate,
        d_70001226_cnt/bill_cnt dish_70001226_bill_rate,
        d_70002523_cnt/bill_cnt dish_70002523_bill_rate,
        d_70002898_cnt/bill_cnt dish_70002898_bill_rate,
        d_90000175_cnt/bill_cnt dish_90000175_bill_rate,
        d_90003056_cnt/bill_cnt dish_90003056_bill_rate,
        d_90003324_cnt/bill_cnt dish_90003324_bill_rate,
        d_90003543_cnt/bill_cnt dish_90003543_bill_rate,
        d_90003656_cnt/bill_cnt dish_90003656_bill_rate,
        d_90003967_cnt/bill_cnt dish_90003967_bill_rate,
        d_90004335_cnt/bill_cnt dish_90004335_bill_rate,
        d_90004825_cnt/bill_cnt dish_90004825_bill_rate,
        d_90004975_cnt/bill_cnt dish_90004975_bill_rate,
        d_90005057_cnt/bill_cnt dish_90005057_bill_rate,
        d_90005064_cnt/bill_cnt dish_90005064_bill_rate,
        d_90005109_cnt/bill_cnt dish_90005109_bill_rate,
        d_90005157_cnt/bill_cnt dish_90005157_bill_rate,
        d_90005496_cnt/bill_cnt dish_90005496_bill_rate,
        d_90005628_cnt/bill_cnt dish_90005628_bill_rate,
        d_90005665_cnt/bill_cnt dish_90005665_bill_rate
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
),
history_feature as (
    select mbr_id mbr_id_t3,
        dish_code_list his_dish_list 
    from alg_prd.ads_alg_dish_recommend_base_data_history_agg_df
    where ds='${bizdate}' and mbr_label=${dish_category_code}
)
 
SELECT 
  '' as show_dish_code,
  mbr_id,
  0 target_in_hist,
  is_click,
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
  nvl(his_dish_list,'0') his_dish_list,
  TO_JSON(
    NAMED_STRUCT(
'd_10020005', dish_10020005_bill_rate,
'd_10020007', dish_10020007_bill_rate,
'd_10020009', dish_10020009_bill_rate,
'd_10020017', dish_10020017_bill_rate,
'd_10030017', dish_10030017_bill_rate,
'd_10030091', dish_10030091_bill_rate,
'd_10030093', dish_10030093_bill_rate,
'd_10030097', dish_10030097_bill_rate,
'd_10030191', dish_10030191_bill_rate,
'd_10030242', dish_10030242_bill_rate,
'd_10090020', dish_10090020_bill_rate,
'd_10090023', dish_10090023_bill_rate,
'd_10090024', dish_10090024_bill_rate,
'd_70000825', dish_70000825_bill_rate,
'd_70001150', dish_70001150_bill_rate,
'd_70001226', dish_70001226_bill_rate,
'd_70002523', dish_70002523_bill_rate,
'd_70002898', dish_70002898_bill_rate,
'd_90000175', dish_90000175_bill_rate,
'd_90003056', dish_90003056_bill_rate,
'd_90003324', dish_90003324_bill_rate,
'd_90003543', dish_90003543_bill_rate,
'd_90003656', dish_90003656_bill_rate,
'd_90003967', dish_90003967_bill_rate,
'd_90004335', dish_90004335_bill_rate,
'd_90004825', dish_90004825_bill_rate,
'd_90004975', dish_90004975_bill_rate,
'd_90005057', dish_90005057_bill_rate,
'd_90005064', dish_90005064_bill_rate,
'd_90005109', dish_90005109_bill_rate,
'd_90005157', dish_90005157_bill_rate,
'd_90005496', dish_90005496_bill_rate,
'd_90005628', dish_90005628_bill_rate,
'd_90005665', dish_90005665_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

