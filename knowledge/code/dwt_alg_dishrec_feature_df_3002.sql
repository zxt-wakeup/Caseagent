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
'd_11020035', dish_11020035_bill_rate,
'd_70000545', dish_70000545_bill_rate,
'd_90001344', dish_90001344_bill_rate,
'd_90002069', dish_90002069_bill_rate,
'd_90003943', dish_90003943_bill_rate,
'd_90004257', dish_90004257_bill_rate,
'd_90004346', dish_90004346_bill_rate,
'd_90004724', dish_90004724_bill_rate,
'd_90005083', dish_90005083_bill_rate,
'd_90005089', dish_90005089_bill_rate,
'd_90005091', dish_90005091_bill_rate,
'd_90005092', dish_90005092_bill_rate,
'd_90005096', dish_90005096_bill_rate,
'd_90005464', dish_90005464_bill_rate,
'd_90005466', dish_90005466_bill_rate,
'd_90005467', dish_90005467_bill_rate,
'd_90005468', dish_90005468_bill_rate,
'd_90005469', dish_90005469_bill_rate,
'd_90005470', dish_90005470_bill_rate,
'd_90005471', dish_90005471_bill_rate,
'd_90005658', dish_90005658_bill_rate,
'd_90005750', dish_90005750_bill_rate,
'd_90005763', dish_90005763_bill_rate,
'd_90005764', dish_90005764_bill_rate,
'd_90005783', dish_90005783_bill_rate,
'd_90005784', dish_90005784_bill_rate,
'd_90005950', dish_90005950_bill_rate,
'd_90005951', dish_90005951_bill_rate,
'd_90005952', dish_90005952_bill_rate,
'd_90006004', dish_90006004_bill_rate,
'd_90006009', dish_90006009_bill_rate,
'd_90006113', dish_90006113_bill_rate,
'd_90006164', dish_90006164_bill_rate,
'd_90006165', dish_90006165_bill_rate,
'd_90006423', dish_90006423_bill_rate,
'd_90006464', dish_90006464_bill_rate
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
'd_11020035', dish_11020035_bill_rate,
'd_70000545', dish_70000545_bill_rate,
'd_90001344', dish_90001344_bill_rate,
'd_90002069', dish_90002069_bill_rate,
'd_90003943', dish_90003943_bill_rate,
'd_90004257', dish_90004257_bill_rate,
'd_90004346', dish_90004346_bill_rate,
'd_90004724', dish_90004724_bill_rate,
'd_90005083', dish_90005083_bill_rate,
'd_90005089', dish_90005089_bill_rate,
'd_90005091', dish_90005091_bill_rate,
'd_90005092', dish_90005092_bill_rate,
'd_90005096', dish_90005096_bill_rate,
'd_90005464', dish_90005464_bill_rate,
'd_90005466', dish_90005466_bill_rate,
'd_90005467', dish_90005467_bill_rate,
'd_90005468', dish_90005468_bill_rate,
'd_90005469', dish_90005469_bill_rate,
'd_90005470', dish_90005470_bill_rate,
'd_90005471', dish_90005471_bill_rate,
'd_90005658', dish_90005658_bill_rate,
'd_90005750', dish_90005750_bill_rate,
'd_90005763', dish_90005763_bill_rate,
'd_90005764', dish_90005764_bill_rate,
'd_90005783', dish_90005783_bill_rate,
'd_90005784', dish_90005784_bill_rate,
'd_90005950', dish_90005950_bill_rate,
'd_90005951', dish_90005951_bill_rate,
'd_90005952', dish_90005952_bill_rate,
'd_90006004', dish_90006004_bill_rate,
'd_90006009', dish_90006009_bill_rate,
'd_90006113', dish_90006113_bill_rate,
'd_90006164', dish_90006164_bill_rate,
'd_90006165', dish_90006165_bill_rate,
'd_90006423', dish_90006423_bill_rate,
'd_90006464', dish_90006464_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

