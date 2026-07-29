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
'd_09010206', dish_09010206_bill_rate,
'd_70001216', dish_70001216_bill_rate,
'd_90001418', dish_90001418_bill_rate,
'd_90001423', dish_90001423_bill_rate,
'd_90001866', dish_90001866_bill_rate,
'd_90001868', dish_90001868_bill_rate,
'd_90001870', dish_90001870_bill_rate,
'd_90001871', dish_90001871_bill_rate,
'd_90001872', dish_90001872_bill_rate,
'd_90001873', dish_90001873_bill_rate,
'd_90001874', dish_90001874_bill_rate,
'd_90001875', dish_90001875_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002014', dish_90002014_bill_rate,
'd_90002483', dish_90002483_bill_rate,
'd_90002484', dish_90002484_bill_rate,
'd_90002485', dish_90002485_bill_rate,
'd_90002486', dish_90002486_bill_rate,
'd_90002487', dish_90002487_bill_rate,
'd_90002488', dish_90002488_bill_rate,
'd_90002489', dish_90002489_bill_rate,
'd_90002492', dish_90002492_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003887', dish_90003887_bill_rate,
'd_90004278', dish_90004278_bill_rate,
'd_90004279', dish_90004279_bill_rate,
'd_90004280', dish_90004280_bill_rate,
'd_90004282', dish_90004282_bill_rate,
'd_90004286', dish_90004286_bill_rate,
'd_90004292', dish_90004292_bill_rate,
'd_90004293', dish_90004293_bill_rate,
'd_90004294', dish_90004294_bill_rate,
'd_90004338', dish_90004338_bill_rate,
'd_90004495', dish_90004495_bill_rate,
'd_90004496', dish_90004496_bill_rate,
'd_90004497', dish_90004497_bill_rate,
'd_90004499', dish_90004499_bill_rate,
'd_90004500', dish_90004500_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004508', dish_90004508_bill_rate,
'd_90004658', dish_90004658_bill_rate,
'd_90004659', dish_90004659_bill_rate,
'd_90004774', dish_90004774_bill_rate,
'd_90004777', dish_90004777_bill_rate,
'd_90004789', dish_90004789_bill_rate,
'd_90004790', dish_90004790_bill_rate,
'd_90004793', dish_90004793_bill_rate,
'd_90004795', dish_90004795_bill_rate,
'd_90004798', dish_90004798_bill_rate,
'd_90004875', dish_90004875_bill_rate,
'd_90005121', dish_90005121_bill_rate,
'd_90005386', dish_90005386_bill_rate,
'd_90005387', dish_90005387_bill_rate,
'd_90005456', dish_90005456_bill_rate,
'd_90005458', dish_90005458_bill_rate,
'd_90005462', dish_90005462_bill_rate,
'd_90005520', dish_90005520_bill_rate,
'd_90005523', dish_90005523_bill_rate,
'd_90005524', dish_90005524_bill_rate,
'd_90005528', dish_90005528_bill_rate,
'd_90005616', dish_90005616_bill_rate,
'd_90005821', dish_90005821_bill_rate,
'd_90005822', dish_90005822_bill_rate,
'd_90005823', dish_90005823_bill_rate,
'd_90005824', dish_90005824_bill_rate,
'd_90005877', dish_90005877_bill_rate,
'd_90005932', dish_90005932_bill_rate,
'd_90005971', dish_90005971_bill_rate,
'd_90006176', dish_90006176_bill_rate,
'd_90006368', dish_90006368_bill_rate,
'd_90006370', dish_90006370_bill_rate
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
'd_09010206', dish_09010206_bill_rate,
'd_70001216', dish_70001216_bill_rate,
'd_90001418', dish_90001418_bill_rate,
'd_90001423', dish_90001423_bill_rate,
'd_90001866', dish_90001866_bill_rate,
'd_90001868', dish_90001868_bill_rate,
'd_90001870', dish_90001870_bill_rate,
'd_90001871', dish_90001871_bill_rate,
'd_90001872', dish_90001872_bill_rate,
'd_90001873', dish_90001873_bill_rate,
'd_90001874', dish_90001874_bill_rate,
'd_90001875', dish_90001875_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002014', dish_90002014_bill_rate,
'd_90002483', dish_90002483_bill_rate,
'd_90002484', dish_90002484_bill_rate,
'd_90002485', dish_90002485_bill_rate,
'd_90002486', dish_90002486_bill_rate,
'd_90002487', dish_90002487_bill_rate,
'd_90002488', dish_90002488_bill_rate,
'd_90002489', dish_90002489_bill_rate,
'd_90002492', dish_90002492_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003887', dish_90003887_bill_rate,
'd_90004278', dish_90004278_bill_rate,
'd_90004279', dish_90004279_bill_rate,
'd_90004280', dish_90004280_bill_rate,
'd_90004282', dish_90004282_bill_rate,
'd_90004286', dish_90004286_bill_rate,
'd_90004292', dish_90004292_bill_rate,
'd_90004293', dish_90004293_bill_rate,
'd_90004294', dish_90004294_bill_rate,
'd_90004338', dish_90004338_bill_rate,
'd_90004495', dish_90004495_bill_rate,
'd_90004496', dish_90004496_bill_rate,
'd_90004497', dish_90004497_bill_rate,
'd_90004499', dish_90004499_bill_rate,
'd_90004500', dish_90004500_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004508', dish_90004508_bill_rate,
'd_90004658', dish_90004658_bill_rate,
'd_90004659', dish_90004659_bill_rate,
'd_90004774', dish_90004774_bill_rate,
'd_90004777', dish_90004777_bill_rate,
'd_90004789', dish_90004789_bill_rate,
'd_90004790', dish_90004790_bill_rate,
'd_90004793', dish_90004793_bill_rate,
'd_90004795', dish_90004795_bill_rate,
'd_90004798', dish_90004798_bill_rate,
'd_90004875', dish_90004875_bill_rate,
'd_90005121', dish_90005121_bill_rate,
'd_90005386', dish_90005386_bill_rate,
'd_90005387', dish_90005387_bill_rate,
'd_90005456', dish_90005456_bill_rate,
'd_90005458', dish_90005458_bill_rate,
'd_90005462', dish_90005462_bill_rate,
'd_90005520', dish_90005520_bill_rate,
'd_90005523', dish_90005523_bill_rate,
'd_90005524', dish_90005524_bill_rate,
'd_90005528', dish_90005528_bill_rate,
'd_90005616', dish_90005616_bill_rate,
'd_90005821', dish_90005821_bill_rate,
'd_90005822', dish_90005822_bill_rate,
'd_90005823', dish_90005823_bill_rate,
'd_90005824', dish_90005824_bill_rate,
'd_90005877', dish_90005877_bill_rate,
'd_90005932', dish_90005932_bill_rate,
'd_90005971', dish_90005971_bill_rate,
'd_90006176', dish_90006176_bill_rate,
'd_90006368', dish_90006368_bill_rate,
'd_90006370', dish_90006370_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

