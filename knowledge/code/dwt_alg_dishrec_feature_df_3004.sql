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
        d_11010011_cnt/bill_cnt dish_11010011_bill_rate,
        d_11010182_cnt/bill_cnt dish_11010182_bill_rate,
        d_11010183_cnt/bill_cnt dish_11010183_bill_rate,
        d_11010252_cnt/bill_cnt dish_11010252_bill_rate,
        d_11010292_cnt/bill_cnt dish_11010292_bill_rate,
        d_11010428_cnt/bill_cnt dish_11010428_bill_rate,
        d_70000078_cnt/bill_cnt dish_70000078_bill_rate,
        d_70000281_cnt/bill_cnt dish_70000281_bill_rate,
        d_70000467_cnt/bill_cnt dish_70000467_bill_rate,
        d_70000838_cnt/bill_cnt dish_70000838_bill_rate,
        d_70001779_cnt/bill_cnt dish_70001779_bill_rate,
        d_90000553_cnt/bill_cnt dish_90000553_bill_rate,
        d_90001607_cnt/bill_cnt dish_90001607_bill_rate,
        d_90001898_cnt/bill_cnt dish_90001898_bill_rate,
        d_90002771_cnt/bill_cnt dish_90002771_bill_rate,
        d_90003266_cnt/bill_cnt dish_90003266_bill_rate,
        d_90003501_cnt/bill_cnt dish_90003501_bill_rate,
        d_90003847_cnt/bill_cnt dish_90003847_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004216_cnt/bill_cnt dish_90004216_bill_rate,
        d_90004880_cnt/bill_cnt dish_90004880_bill_rate,
        d_90004956_cnt/bill_cnt dish_90004956_bill_rate,
        d_90004976_cnt/bill_cnt dish_90004976_bill_rate,
        d_90005026_cnt/bill_cnt dish_90005026_bill_rate,
        d_90005158_cnt/bill_cnt dish_90005158_bill_rate,
        d_90005159_cnt/bill_cnt dish_90005159_bill_rate,
        d_90005216_cnt/bill_cnt dish_90005216_bill_rate,
        d_90005377_cnt/bill_cnt dish_90005377_bill_rate,
        d_90005493_cnt/bill_cnt dish_90005493_bill_rate,
        d_90005495_cnt/bill_cnt dish_90005495_bill_rate,
        d_90005540_cnt/bill_cnt dish_90005540_bill_rate,
        d_90005571_cnt/bill_cnt dish_90005571_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005660_cnt/bill_cnt dish_90005660_bill_rate,
        d_90006021_cnt/bill_cnt dish_90006021_bill_rate,
        d_90006070_cnt/bill_cnt dish_90006070_bill_rate,
        d_90006166_cnt/bill_cnt dish_90006166_bill_rate,
        d_90006167_cnt/bill_cnt dish_90006167_bill_rate,
        d_90006168_cnt/bill_cnt dish_90006168_bill_rate,
        d_90006169_cnt/bill_cnt dish_90006169_bill_rate,
        d_90006185_cnt/bill_cnt dish_90006185_bill_rate,
        d_90006186_cnt/bill_cnt dish_90006186_bill_rate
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
'd_11010011', dish_11010011_bill_rate,
'd_11010182', dish_11010182_bill_rate,
'd_11010183', dish_11010183_bill_rate,
'd_11010252', dish_11010252_bill_rate,
'd_11010292', dish_11010292_bill_rate,
'd_11010428', dish_11010428_bill_rate,
'd_70000078', dish_70000078_bill_rate,
'd_70000281', dish_70000281_bill_rate,
'd_70000467', dish_70000467_bill_rate,
'd_70000838', dish_70000838_bill_rate,
'd_70001779', dish_70001779_bill_rate,
'd_90000553', dish_90000553_bill_rate,
'd_90001607', dish_90001607_bill_rate,
'd_90001898', dish_90001898_bill_rate,
'd_90002771', dish_90002771_bill_rate,
'd_90003266', dish_90003266_bill_rate,
'd_90003501', dish_90003501_bill_rate,
'd_90003847', dish_90003847_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004216', dish_90004216_bill_rate,
'd_90004880', dish_90004880_bill_rate,
'd_90004956', dish_90004956_bill_rate,
'd_90004976', dish_90004976_bill_rate,
'd_90005026', dish_90005026_bill_rate,
'd_90005158', dish_90005158_bill_rate,
'd_90005159', dish_90005159_bill_rate,
'd_90005216', dish_90005216_bill_rate,
'd_90005377', dish_90005377_bill_rate,
'd_90005493', dish_90005493_bill_rate,
'd_90005495', dish_90005495_bill_rate,
'd_90005540', dish_90005540_bill_rate,
'd_90005571', dish_90005571_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005660', dish_90005660_bill_rate,
'd_90006021', dish_90006021_bill_rate,
'd_90006070', dish_90006070_bill_rate,
'd_90006166', dish_90006166_bill_rate,
'd_90006167', dish_90006167_bill_rate,
'd_90006168', dish_90006168_bill_rate,
'd_90006169', dish_90006169_bill_rate,
'd_90006185', dish_90006185_bill_rate,
'd_90006186', dish_90006186_bill_rate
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
        d_11010011_cnt/bill_cnt dish_11010011_bill_rate,
        d_11010182_cnt/bill_cnt dish_11010182_bill_rate,
        d_11010183_cnt/bill_cnt dish_11010183_bill_rate,
        d_11010252_cnt/bill_cnt dish_11010252_bill_rate,
        d_11010292_cnt/bill_cnt dish_11010292_bill_rate,
        d_11010428_cnt/bill_cnt dish_11010428_bill_rate,
        d_70000078_cnt/bill_cnt dish_70000078_bill_rate,
        d_70000281_cnt/bill_cnt dish_70000281_bill_rate,
        d_70000467_cnt/bill_cnt dish_70000467_bill_rate,
        d_70000838_cnt/bill_cnt dish_70000838_bill_rate,
        d_70001779_cnt/bill_cnt dish_70001779_bill_rate,
        d_90000553_cnt/bill_cnt dish_90000553_bill_rate,
        d_90001607_cnt/bill_cnt dish_90001607_bill_rate,
        d_90001898_cnt/bill_cnt dish_90001898_bill_rate,
        d_90002771_cnt/bill_cnt dish_90002771_bill_rate,
        d_90003266_cnt/bill_cnt dish_90003266_bill_rate,
        d_90003501_cnt/bill_cnt dish_90003501_bill_rate,
        d_90003847_cnt/bill_cnt dish_90003847_bill_rate,
        d_90003977_cnt/bill_cnt dish_90003977_bill_rate,
        d_90003978_cnt/bill_cnt dish_90003978_bill_rate,
        d_90004216_cnt/bill_cnt dish_90004216_bill_rate,
        d_90004880_cnt/bill_cnt dish_90004880_bill_rate,
        d_90004956_cnt/bill_cnt dish_90004956_bill_rate,
        d_90004976_cnt/bill_cnt dish_90004976_bill_rate,
        d_90005026_cnt/bill_cnt dish_90005026_bill_rate,
        d_90005158_cnt/bill_cnt dish_90005158_bill_rate,
        d_90005159_cnt/bill_cnt dish_90005159_bill_rate,
        d_90005216_cnt/bill_cnt dish_90005216_bill_rate,
        d_90005377_cnt/bill_cnt dish_90005377_bill_rate,
        d_90005493_cnt/bill_cnt dish_90005493_bill_rate,
        d_90005495_cnt/bill_cnt dish_90005495_bill_rate,
        d_90005540_cnt/bill_cnt dish_90005540_bill_rate,
        d_90005571_cnt/bill_cnt dish_90005571_bill_rate,
        d_90005659_cnt/bill_cnt dish_90005659_bill_rate,
        d_90005660_cnt/bill_cnt dish_90005660_bill_rate,
        d_90006021_cnt/bill_cnt dish_90006021_bill_rate,
        d_90006070_cnt/bill_cnt dish_90006070_bill_rate,
        d_90006166_cnt/bill_cnt dish_90006166_bill_rate,
        d_90006167_cnt/bill_cnt dish_90006167_bill_rate,
        d_90006168_cnt/bill_cnt dish_90006168_bill_rate,
        d_90006169_cnt/bill_cnt dish_90006169_bill_rate,
        d_90006185_cnt/bill_cnt dish_90006185_bill_rate,
        d_90006186_cnt/bill_cnt dish_90006186_bill_rate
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
'd_11010011', dish_11010011_bill_rate,
'd_11010182', dish_11010182_bill_rate,
'd_11010183', dish_11010183_bill_rate,
'd_11010252', dish_11010252_bill_rate,
'd_11010292', dish_11010292_bill_rate,
'd_11010428', dish_11010428_bill_rate,
'd_70000078', dish_70000078_bill_rate,
'd_70000281', dish_70000281_bill_rate,
'd_70000467', dish_70000467_bill_rate,
'd_70000838', dish_70000838_bill_rate,
'd_70001779', dish_70001779_bill_rate,
'd_90000553', dish_90000553_bill_rate,
'd_90001607', dish_90001607_bill_rate,
'd_90001898', dish_90001898_bill_rate,
'd_90002771', dish_90002771_bill_rate,
'd_90003266', dish_90003266_bill_rate,
'd_90003501', dish_90003501_bill_rate,
'd_90003847', dish_90003847_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004216', dish_90004216_bill_rate,
'd_90004880', dish_90004880_bill_rate,
'd_90004956', dish_90004956_bill_rate,
'd_90004976', dish_90004976_bill_rate,
'd_90005026', dish_90005026_bill_rate,
'd_90005158', dish_90005158_bill_rate,
'd_90005159', dish_90005159_bill_rate,
'd_90005216', dish_90005216_bill_rate,
'd_90005377', dish_90005377_bill_rate,
'd_90005493', dish_90005493_bill_rate,
'd_90005495', dish_90005495_bill_rate,
'd_90005540', dish_90005540_bill_rate,
'd_90005571', dish_90005571_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005660', dish_90005660_bill_rate,
'd_90006021', dish_90006021_bill_rate,
'd_90006070', dish_90006070_bill_rate,
'd_90006166', dish_90006166_bill_rate,
'd_90006167', dish_90006167_bill_rate,
'd_90006168', dish_90006168_bill_rate,
'd_90006169', dish_90006169_bill_rate,
'd_90006185', dish_90006185_bill_rate,
'd_90006186', dish_90006186_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

