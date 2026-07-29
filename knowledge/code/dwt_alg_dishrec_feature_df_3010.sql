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
'd_03010021', dish_03010021_bill_rate,
'd_09010311', dish_09010311_bill_rate,
'd_09040119', dish_09040119_bill_rate,
'd_09040432', dish_09040432_bill_rate,
'd_10020021', dish_10020021_bill_rate,
'd_10020025', dish_10020025_bill_rate,
'd_10020027', dish_10020027_bill_rate,
'd_10020029', dish_10020029_bill_rate,
'd_10020031', dish_10020031_bill_rate,
'd_10020041', dish_10020041_bill_rate,
'd_10020049', dish_10020049_bill_rate,
'd_10020051', dish_10020051_bill_rate,
'd_10020053', dish_10020053_bill_rate,
'd_10020061', dish_10020061_bill_rate,
'd_10020063', dish_10020063_bill_rate,
'd_10020065', dish_10020065_bill_rate,
'd_10020067', dish_10020067_bill_rate,
'd_10020069', dish_10020069_bill_rate,
'd_10020071', dish_10020071_bill_rate,
'd_10020073', dish_10020073_bill_rate,
'd_10020075', dish_10020075_bill_rate,
'd_10020087', dish_10020087_bill_rate,
'd_10020095', dish_10020095_bill_rate,
'd_10020115', dish_10020115_bill_rate,
'd_10020140', dish_10020140_bill_rate,
'd_10020154', dish_10020154_bill_rate,
'd_10020160', dish_10020160_bill_rate,
'd_10020162', dish_10020162_bill_rate,
'd_10020175', dish_10020175_bill_rate,
'd_10020214', dish_10020214_bill_rate,
'd_10020456', dish_10020456_bill_rate,
'd_10020524', dish_10020524_bill_rate,
'd_10020560', dish_10020560_bill_rate,
'd_10020608', dish_10020608_bill_rate,
'd_10020611', dish_10020611_bill_rate,
'd_10030056', dish_10030056_bill_rate,
'd_10030101', dish_10030101_bill_rate,
'd_10030155', dish_10030155_bill_rate,
'd_10030193', dish_10030193_bill_rate,
'd_10030280', dish_10030280_bill_rate,
'd_10030292', dish_10030292_bill_rate,
'd_10030298', dish_10030298_bill_rate,
'd_10030307', dish_10030307_bill_rate,
'd_10030328', dish_10030328_bill_rate,
'd_10030335', dish_10030335_bill_rate,
'd_10140009', dish_10140009_bill_rate,
'd_14040039', dish_14040039_bill_rate,
'd_70000778', dish_70000778_bill_rate,
'd_70000950', dish_70000950_bill_rate,
'd_70001063', dish_70001063_bill_rate,
'd_70001171', dish_70001171_bill_rate,
'd_70002233', dish_70002233_bill_rate,
'd_70002566', dish_70002566_bill_rate,
'd_70002873', dish_70002873_bill_rate,
'd_90000100', dish_90000100_bill_rate,
'd_90000124', dish_90000124_bill_rate,
'd_90000430', dish_90000430_bill_rate,
'd_90002085', dish_90002085_bill_rate,
'd_90002246', dish_90002246_bill_rate,
'd_90002717', dish_90002717_bill_rate,
'd_90003120', dish_90003120_bill_rate,
'd_90003236', dish_90003236_bill_rate,
'd_90003351', dish_90003351_bill_rate,
'd_90003419', dish_90003419_bill_rate,
'd_90003508', dish_90003508_bill_rate,
'd_90003693', dish_90003693_bill_rate,
'd_90003940', dish_90003940_bill_rate,
'd_90004052', dish_90004052_bill_rate,
'd_90004087', dish_90004087_bill_rate,
'd_90004235', dish_90004235_bill_rate,
'd_90004258', dish_90004258_bill_rate,
'd_90004334', dish_90004334_bill_rate,
'd_90004337', dish_90004337_bill_rate,
'd_90004802', dish_90004802_bill_rate,
'd_90005002', dish_90005002_bill_rate,
'd_90005003', dish_90005003_bill_rate,
'd_90005134', dish_90005134_bill_rate,
'd_90005150', dish_90005150_bill_rate,
'd_90005151', dish_90005151_bill_rate,
'd_90005153', dish_90005153_bill_rate,
'd_90005154', dish_90005154_bill_rate,
'd_90005155', dish_90005155_bill_rate,
'd_90005338', dish_90005338_bill_rate,
'd_90005339', dish_90005339_bill_rate,
'd_90005384', dish_90005384_bill_rate,
'd_90005446', dish_90005446_bill_rate,
'd_90005518', dish_90005518_bill_rate,
'd_90005581', dish_90005581_bill_rate,
'd_90005582', dish_90005582_bill_rate,
'd_90005634', dish_90005634_bill_rate,
'd_90005663', dish_90005663_bill_rate,
'd_90005697', dish_90005697_bill_rate,
'd_90005698', dish_90005698_bill_rate,
'd_90005808', dish_90005808_bill_rate,
'd_90006036', dish_90006036_bill_rate,
'd_90006038', dish_90006038_bill_rate,
'd_90006040', dish_90006040_bill_rate,
'd_90006098', dish_90006098_bill_rate,
'd_90006102', dish_90006102_bill_rate,
'd_90006103', dish_90006103_bill_rate,
'd_90006104', dish_90006104_bill_rate,
'd_90006105', dish_90006105_bill_rate,
'd_90006106', dish_90006106_bill_rate,
'd_90006107', dish_90006107_bill_rate,
'd_90006108', dish_90006108_bill_rate,
'd_90006109', dish_90006109_bill_rate,
'd_90006110', dish_90006110_bill_rate,
'd_90006177', dish_90006177_bill_rate,
'd_90006250', dish_90006250_bill_rate,
'd_90006266', dish_90006266_bill_rate,
'd_90006421', dish_90006421_bill_rate,
'd_90006436', dish_90006436_bill_rate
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
'd_03010021', dish_03010021_bill_rate,
'd_09010311', dish_09010311_bill_rate,
'd_09040119', dish_09040119_bill_rate,
'd_09040432', dish_09040432_bill_rate,
'd_10020021', dish_10020021_bill_rate,
'd_10020025', dish_10020025_bill_rate,
'd_10020027', dish_10020027_bill_rate,
'd_10020029', dish_10020029_bill_rate,
'd_10020031', dish_10020031_bill_rate,
'd_10020041', dish_10020041_bill_rate,
'd_10020049', dish_10020049_bill_rate,
'd_10020051', dish_10020051_bill_rate,
'd_10020053', dish_10020053_bill_rate,
'd_10020061', dish_10020061_bill_rate,
'd_10020063', dish_10020063_bill_rate,
'd_10020065', dish_10020065_bill_rate,
'd_10020067', dish_10020067_bill_rate,
'd_10020069', dish_10020069_bill_rate,
'd_10020071', dish_10020071_bill_rate,
'd_10020073', dish_10020073_bill_rate,
'd_10020075', dish_10020075_bill_rate,
'd_10020087', dish_10020087_bill_rate,
'd_10020095', dish_10020095_bill_rate,
'd_10020115', dish_10020115_bill_rate,
'd_10020140', dish_10020140_bill_rate,
'd_10020154', dish_10020154_bill_rate,
'd_10020160', dish_10020160_bill_rate,
'd_10020162', dish_10020162_bill_rate,
'd_10020175', dish_10020175_bill_rate,
'd_10020214', dish_10020214_bill_rate,
'd_10020456', dish_10020456_bill_rate,
'd_10020524', dish_10020524_bill_rate,
'd_10020560', dish_10020560_bill_rate,
'd_10020608', dish_10020608_bill_rate,
'd_10020611', dish_10020611_bill_rate,
'd_10030056', dish_10030056_bill_rate,
'd_10030101', dish_10030101_bill_rate,
'd_10030155', dish_10030155_bill_rate,
'd_10030193', dish_10030193_bill_rate,
'd_10030280', dish_10030280_bill_rate,
'd_10030292', dish_10030292_bill_rate,
'd_10030298', dish_10030298_bill_rate,
'd_10030307', dish_10030307_bill_rate,
'd_10030328', dish_10030328_bill_rate,
'd_10030335', dish_10030335_bill_rate,
'd_10140009', dish_10140009_bill_rate,
'd_14040039', dish_14040039_bill_rate,
'd_70000778', dish_70000778_bill_rate,
'd_70000950', dish_70000950_bill_rate,
'd_70001063', dish_70001063_bill_rate,
'd_70001171', dish_70001171_bill_rate,
'd_70002233', dish_70002233_bill_rate,
'd_70002566', dish_70002566_bill_rate,
'd_70002873', dish_70002873_bill_rate,
'd_90000100', dish_90000100_bill_rate,
'd_90000124', dish_90000124_bill_rate,
'd_90000430', dish_90000430_bill_rate,
'd_90002085', dish_90002085_bill_rate,
'd_90002246', dish_90002246_bill_rate,
'd_90002717', dish_90002717_bill_rate,
'd_90003120', dish_90003120_bill_rate,
'd_90003236', dish_90003236_bill_rate,
'd_90003351', dish_90003351_bill_rate,
'd_90003419', dish_90003419_bill_rate,
'd_90003508', dish_90003508_bill_rate,
'd_90003693', dish_90003693_bill_rate,
'd_90003940', dish_90003940_bill_rate,
'd_90004052', dish_90004052_bill_rate,
'd_90004087', dish_90004087_bill_rate,
'd_90004235', dish_90004235_bill_rate,
'd_90004258', dish_90004258_bill_rate,
'd_90004334', dish_90004334_bill_rate,
'd_90004337', dish_90004337_bill_rate,
'd_90004802', dish_90004802_bill_rate,
'd_90005002', dish_90005002_bill_rate,
'd_90005003', dish_90005003_bill_rate,
'd_90005134', dish_90005134_bill_rate,
'd_90005150', dish_90005150_bill_rate,
'd_90005151', dish_90005151_bill_rate,
'd_90005153', dish_90005153_bill_rate,
'd_90005154', dish_90005154_bill_rate,
'd_90005155', dish_90005155_bill_rate,
'd_90005338', dish_90005338_bill_rate,
'd_90005339', dish_90005339_bill_rate,
'd_90005384', dish_90005384_bill_rate,
'd_90005446', dish_90005446_bill_rate,
'd_90005518', dish_90005518_bill_rate,
'd_90005581', dish_90005581_bill_rate,
'd_90005582', dish_90005582_bill_rate,
'd_90005634', dish_90005634_bill_rate,
'd_90005663', dish_90005663_bill_rate,
'd_90005697', dish_90005697_bill_rate,
'd_90005698', dish_90005698_bill_rate,
'd_90005808', dish_90005808_bill_rate,
'd_90006036', dish_90006036_bill_rate,
'd_90006038', dish_90006038_bill_rate,
'd_90006040', dish_90006040_bill_rate,
'd_90006098', dish_90006098_bill_rate,
'd_90006102', dish_90006102_bill_rate,
'd_90006103', dish_90006103_bill_rate,
'd_90006104', dish_90006104_bill_rate,
'd_90006105', dish_90006105_bill_rate,
'd_90006106', dish_90006106_bill_rate,
'd_90006107', dish_90006107_bill_rate,
'd_90006108', dish_90006108_bill_rate,
'd_90006109', dish_90006109_bill_rate,
'd_90006110', dish_90006110_bill_rate,
'd_90006177', dish_90006177_bill_rate,
'd_90006250', dish_90006250_bill_rate,
'd_90006266', dish_90006266_bill_rate,
'd_90006421', dish_90006421_bill_rate,
'd_90006436', dish_90006436_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;
