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
        d_13020019_cnt/bill_cnt dish_13020019_bill_rate,
        d_13020032_cnt/bill_cnt dish_13020032_bill_rate,
        d_13020034_cnt/bill_cnt dish_13020034_bill_rate,
        d_13020038_cnt/bill_cnt dish_13020038_bill_rate,
        d_13020065_cnt/bill_cnt dish_13020065_bill_rate,
        d_13020133_cnt/bill_cnt dish_13020133_bill_rate,
        d_13020148_cnt/bill_cnt dish_13020148_bill_rate,
        d_13020219_cnt/bill_cnt dish_13020219_bill_rate,
        d_13020227_cnt/bill_cnt dish_13020227_bill_rate,
        d_13020269_cnt/bill_cnt dish_13020269_bill_rate,
        d_13020365_cnt/bill_cnt dish_13020365_bill_rate,
        d_13020366_cnt/bill_cnt dish_13020366_bill_rate,
        d_13020367_cnt/bill_cnt dish_13020367_bill_rate,
        d_13020384_cnt/bill_cnt dish_13020384_bill_rate,
        d_13020394_cnt/bill_cnt dish_13020394_bill_rate,
        d_13020396_cnt/bill_cnt dish_13020396_bill_rate,
        d_13020495_cnt/bill_cnt dish_13020495_bill_rate,
        d_13040001_cnt/bill_cnt dish_13040001_bill_rate,
        d_13040002_cnt/bill_cnt dish_13040002_bill_rate,
        d_13040003_cnt/bill_cnt dish_13040003_bill_rate,
        d_13040010_cnt/bill_cnt dish_13040010_bill_rate,
        d_13040017_cnt/bill_cnt dish_13040017_bill_rate,
        d_13040025_cnt/bill_cnt dish_13040025_bill_rate,
        d_13040033_cnt/bill_cnt dish_13040033_bill_rate,
        d_13040037_cnt/bill_cnt dish_13040037_bill_rate,
        d_13040060_cnt/bill_cnt dish_13040060_bill_rate,
        d_13040077_cnt/bill_cnt dish_13040077_bill_rate,
        d_13040105_cnt/bill_cnt dish_13040105_bill_rate,
        d_13040274_cnt/bill_cnt dish_13040274_bill_rate,
        d_13040284_cnt/bill_cnt dish_13040284_bill_rate,
        d_13040320_cnt/bill_cnt dish_13040320_bill_rate,
        d_13070002_cnt/bill_cnt dish_13070002_bill_rate,
        d_70000588_cnt/bill_cnt dish_70000588_bill_rate,
        d_70000621_cnt/bill_cnt dish_70000621_bill_rate,
        d_70000622_cnt/bill_cnt dish_70000622_bill_rate,
        d_70000719_cnt/bill_cnt dish_70000719_bill_rate,
        d_70000720_cnt/bill_cnt dish_70000720_bill_rate,
        d_70000745_cnt/bill_cnt dish_70000745_bill_rate,
        d_70000773_cnt/bill_cnt dish_70000773_bill_rate,
        d_70000776_cnt/bill_cnt dish_70000776_bill_rate,
        d_70000777_cnt/bill_cnt dish_70000777_bill_rate,
        d_70000824_cnt/bill_cnt dish_70000824_bill_rate,
        d_70000834_cnt/bill_cnt dish_70000834_bill_rate,
        d_70000954_cnt/bill_cnt dish_70000954_bill_rate,
        d_70000993_cnt/bill_cnt dish_70000993_bill_rate,
        d_70001180_cnt/bill_cnt dish_70001180_bill_rate,
        d_70001467_cnt/bill_cnt dish_70001467_bill_rate,
        d_70001796_cnt/bill_cnt dish_70001796_bill_rate,
        d_90000094_cnt/bill_cnt dish_90000094_bill_rate,
        d_90000795_cnt/bill_cnt dish_90000795_bill_rate,
        d_90000821_cnt/bill_cnt dish_90000821_bill_rate,
        d_90001296_cnt/bill_cnt dish_90001296_bill_rate,
        d_90001334_cnt/bill_cnt dish_90001334_bill_rate,
        d_90001438_cnt/bill_cnt dish_90001438_bill_rate,
        d_90001467_cnt/bill_cnt dish_90001467_bill_rate,
        d_90001481_cnt/bill_cnt dish_90001481_bill_rate,
        d_90001519_cnt/bill_cnt dish_90001519_bill_rate,
        d_90001521_cnt/bill_cnt dish_90001521_bill_rate,
        d_90001584_cnt/bill_cnt dish_90001584_bill_rate,
        d_90001639_cnt/bill_cnt dish_90001639_bill_rate,
        d_90001772_cnt/bill_cnt dish_90001772_bill_rate,
        d_90001956_cnt/bill_cnt dish_90001956_bill_rate,
        d_90002080_cnt/bill_cnt dish_90002080_bill_rate,
        d_90002228_cnt/bill_cnt dish_90002228_bill_rate,
        d_90002234_cnt/bill_cnt dish_90002234_bill_rate,
        d_90002298_cnt/bill_cnt dish_90002298_bill_rate,
        d_90003355_cnt/bill_cnt dish_90003355_bill_rate,
        d_90003389_cnt/bill_cnt dish_90003389_bill_rate,
        d_90004046_cnt/bill_cnt dish_90004046_bill_rate,
        d_90004208_cnt/bill_cnt dish_90004208_bill_rate,
        d_90004584_cnt/bill_cnt dish_90004584_bill_rate,
        d_90004615_cnt/bill_cnt dish_90004615_bill_rate,
        d_90004616_cnt/bill_cnt dish_90004616_bill_rate,
        d_90004681_cnt/bill_cnt dish_90004681_bill_rate,
        d_90004963_cnt/bill_cnt dish_90004963_bill_rate,
        d_90004965_cnt/bill_cnt dish_90004965_bill_rate,
        d_90004966_cnt/bill_cnt dish_90004966_bill_rate,
        d_90004967_cnt/bill_cnt dish_90004967_bill_rate,
        d_90004968_cnt/bill_cnt dish_90004968_bill_rate,
        d_90004969_cnt/bill_cnt dish_90004969_bill_rate,
        d_90004970_cnt/bill_cnt dish_90004970_bill_rate,
        d_90004971_cnt/bill_cnt dish_90004971_bill_rate,
        d_90004973_cnt/bill_cnt dish_90004973_bill_rate,
        d_90004974_cnt/bill_cnt dish_90004974_bill_rate,
        d_90005028_cnt/bill_cnt dish_90005028_bill_rate,
        d_90005032_cnt/bill_cnt dish_90005032_bill_rate,
        d_90005063_cnt/bill_cnt dish_90005063_bill_rate,
        d_90005071_cnt/bill_cnt dish_90005071_bill_rate,
        d_90005346_cnt/bill_cnt dish_90005346_bill_rate,
        d_90005350_cnt/bill_cnt dish_90005350_bill_rate,
        d_90005351_cnt/bill_cnt dish_90005351_bill_rate,
        d_90005359_cnt/bill_cnt dish_90005359_bill_rate,
        d_90005360_cnt/bill_cnt dish_90005360_bill_rate,
        d_90005361_cnt/bill_cnt dish_90005361_bill_rate,
        d_90005422_cnt/bill_cnt dish_90005422_bill_rate,
        d_90005424_cnt/bill_cnt dish_90005424_bill_rate,
        d_90005425_cnt/bill_cnt dish_90005425_bill_rate,
        d_90005589_cnt/bill_cnt dish_90005589_bill_rate,
        d_90005687_cnt/bill_cnt dish_90005687_bill_rate,
        d_90005958_cnt/bill_cnt dish_90005958_bill_rate,
        d_90006008_cnt/bill_cnt dish_90006008_bill_rate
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
'd_13020019', dish_13020019_bill_rate,
  'd_13020032', dish_13020032_bill_rate,
  'd_13020034', dish_13020034_bill_rate,
  'd_13020038', dish_13020038_bill_rate,
  'd_13020065', dish_13020065_bill_rate,
  'd_13020133', dish_13020133_bill_rate,
  'd_13020148', dish_13020148_bill_rate,
  'd_13020219', dish_13020219_bill_rate,
  'd_13020227', dish_13020227_bill_rate,
  'd_13020269', dish_13020269_bill_rate,
  'd_13020365', dish_13020365_bill_rate,
  'd_13020366', dish_13020366_bill_rate,
  'd_13020367', dish_13020367_bill_rate,
  'd_13020384', dish_13020384_bill_rate,
  'd_13020394', dish_13020394_bill_rate,
  'd_13020396', dish_13020396_bill_rate,
  'd_13020495', dish_13020495_bill_rate,
  'd_13040001', dish_13040001_bill_rate,
  'd_13040002', dish_13040002_bill_rate,
  'd_13040003', dish_13040003_bill_rate,
  'd_13040010', dish_13040010_bill_rate,
  'd_13040017', dish_13040017_bill_rate,
  'd_13040025', dish_13040025_bill_rate,
  'd_13040033', dish_13040033_bill_rate,
  'd_13040037', dish_13040037_bill_rate,
  'd_13040060', dish_13040060_bill_rate,
  'd_13040077', dish_13040077_bill_rate,
  'd_13040105', dish_13040105_bill_rate,
  'd_13040274', dish_13040274_bill_rate,
  'd_13040284', dish_13040284_bill_rate,
  'd_13040320', dish_13040320_bill_rate,
  'd_13070002', dish_13070002_bill_rate,
  'd_70000588', dish_70000588_bill_rate,
  'd_70000621', dish_70000621_bill_rate,
  'd_70000622', dish_70000622_bill_rate,
  'd_70000719', dish_70000719_bill_rate,
  'd_70000720', dish_70000720_bill_rate,
  'd_70000745', dish_70000745_bill_rate,
  'd_70000773', dish_70000773_bill_rate,
  'd_70000776', dish_70000776_bill_rate,
  'd_70000777', dish_70000777_bill_rate,
  'd_70000824', dish_70000824_bill_rate,
  'd_70000834', dish_70000834_bill_rate,
  'd_70000954', dish_70000954_bill_rate,
  'd_70000993', dish_70000993_bill_rate,
  'd_70001180', dish_70001180_bill_rate,
  'd_70001467', dish_70001467_bill_rate,
  'd_70001796', dish_70001796_bill_rate,
  'd_90000094', dish_90000094_bill_rate,
  'd_90000795', dish_90000795_bill_rate,
  'd_90000821', dish_90000821_bill_rate,
  'd_90001296', dish_90001296_bill_rate,
  'd_90001334', dish_90001334_bill_rate,
  'd_90001438', dish_90001438_bill_rate,
  'd_90001467', dish_90001467_bill_rate,
  'd_90001481', dish_90001481_bill_rate,
  'd_90001519', dish_90001519_bill_rate,
  'd_90001521', dish_90001521_bill_rate,
  'd_90001584', dish_90001584_bill_rate,
  'd_90001639', dish_90001639_bill_rate,
  'd_90001772', dish_90001772_bill_rate,
  'd_90001956', dish_90001956_bill_rate,
  'd_90002080', dish_90002080_bill_rate,
  'd_90002228', dish_90002228_bill_rate,
  'd_90002234', dish_90002234_bill_rate,
  'd_90002298', dish_90002298_bill_rate,
  'd_90003355', dish_90003355_bill_rate,
  'd_90003389', dish_90003389_bill_rate,
  'd_90004046', dish_90004046_bill_rate,
  'd_90004208', dish_90004208_bill_rate,
  'd_90004584', dish_90004584_bill_rate,
  'd_90004615', dish_90004615_bill_rate,
  'd_90004616', dish_90004616_bill_rate,
  'd_90004681', dish_90004681_bill_rate,
  'd_90004963', dish_90004963_bill_rate,
  'd_90004965', dish_90004965_bill_rate,
  'd_90004966', dish_90004966_bill_rate,
  'd_90004967', dish_90004967_bill_rate,
  'd_90004968', dish_90004968_bill_rate,
  'd_90004969', dish_90004969_bill_rate,
  'd_90004970', dish_90004970_bill_rate,
  'd_90004971', dish_90004971_bill_rate,
  'd_90004973', dish_90004973_bill_rate,
  'd_90004974', dish_90004974_bill_rate,
  'd_90005028', dish_90005028_bill_rate,
  'd_90005032', dish_90005032_bill_rate,
  'd_90005063', dish_90005063_bill_rate,
  'd_90005071', dish_90005071_bill_rate,
  'd_90005346', dish_90005346_bill_rate,
  'd_90005350', dish_90005350_bill_rate,
  'd_90005351', dish_90005351_bill_rate,
  'd_90005359', dish_90005359_bill_rate,
  'd_90005360', dish_90005360_bill_rate,
  'd_90005361', dish_90005361_bill_rate,
  'd_90005422', dish_90005422_bill_rate,
  'd_90005424', dish_90005424_bill_rate,
  'd_90005425', dish_90005425_bill_rate,
  'd_90005589', dish_90005589_bill_rate,
  'd_90005687', dish_90005687_bill_rate,
  'd_90005958', dish_90005958_bill_rate,
  'd_90006008', dish_90006008_bill_rate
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
        d_13020019_cnt/bill_cnt dish_13020019_bill_rate,
        d_13020032_cnt/bill_cnt dish_13020032_bill_rate,
        d_13020034_cnt/bill_cnt dish_13020034_bill_rate,
        d_13020038_cnt/bill_cnt dish_13020038_bill_rate,
        d_13020065_cnt/bill_cnt dish_13020065_bill_rate,
        d_13020133_cnt/bill_cnt dish_13020133_bill_rate,
        d_13020148_cnt/bill_cnt dish_13020148_bill_rate,
        d_13020219_cnt/bill_cnt dish_13020219_bill_rate,
        d_13020227_cnt/bill_cnt dish_13020227_bill_rate,
        d_13020269_cnt/bill_cnt dish_13020269_bill_rate,
        d_13020365_cnt/bill_cnt dish_13020365_bill_rate,
        d_13020366_cnt/bill_cnt dish_13020366_bill_rate,
        d_13020367_cnt/bill_cnt dish_13020367_bill_rate,
        d_13020384_cnt/bill_cnt dish_13020384_bill_rate,
        d_13020394_cnt/bill_cnt dish_13020394_bill_rate,
        d_13020396_cnt/bill_cnt dish_13020396_bill_rate,
        d_13020495_cnt/bill_cnt dish_13020495_bill_rate,
        d_13040001_cnt/bill_cnt dish_13040001_bill_rate,
        d_13040002_cnt/bill_cnt dish_13040002_bill_rate,
        d_13040003_cnt/bill_cnt dish_13040003_bill_rate,
        d_13040010_cnt/bill_cnt dish_13040010_bill_rate,
        d_13040017_cnt/bill_cnt dish_13040017_bill_rate,
        d_13040025_cnt/bill_cnt dish_13040025_bill_rate,
        d_13040033_cnt/bill_cnt dish_13040033_bill_rate,
        d_13040037_cnt/bill_cnt dish_13040037_bill_rate,
        d_13040060_cnt/bill_cnt dish_13040060_bill_rate,
        d_13040077_cnt/bill_cnt dish_13040077_bill_rate,
        d_13040105_cnt/bill_cnt dish_13040105_bill_rate,
        d_13040274_cnt/bill_cnt dish_13040274_bill_rate,
        d_13040284_cnt/bill_cnt dish_13040284_bill_rate,
        d_13040320_cnt/bill_cnt dish_13040320_bill_rate,
        d_13070002_cnt/bill_cnt dish_13070002_bill_rate,
        d_70000588_cnt/bill_cnt dish_70000588_bill_rate,
        d_70000621_cnt/bill_cnt dish_70000621_bill_rate,
        d_70000622_cnt/bill_cnt dish_70000622_bill_rate,
        d_70000719_cnt/bill_cnt dish_70000719_bill_rate,
        d_70000720_cnt/bill_cnt dish_70000720_bill_rate,
        d_70000745_cnt/bill_cnt dish_70000745_bill_rate,
        d_70000773_cnt/bill_cnt dish_70000773_bill_rate,
        d_70000776_cnt/bill_cnt dish_70000776_bill_rate,
        d_70000777_cnt/bill_cnt dish_70000777_bill_rate,
        d_70000824_cnt/bill_cnt dish_70000824_bill_rate,
        d_70000834_cnt/bill_cnt dish_70000834_bill_rate,
        d_70000954_cnt/bill_cnt dish_70000954_bill_rate,
        d_70000993_cnt/bill_cnt dish_70000993_bill_rate,
        d_70001180_cnt/bill_cnt dish_70001180_bill_rate,
        d_70001467_cnt/bill_cnt dish_70001467_bill_rate,
        d_70001796_cnt/bill_cnt dish_70001796_bill_rate,
        d_90000094_cnt/bill_cnt dish_90000094_bill_rate,
        d_90000795_cnt/bill_cnt dish_90000795_bill_rate,
        d_90000821_cnt/bill_cnt dish_90000821_bill_rate,
        d_90001296_cnt/bill_cnt dish_90001296_bill_rate,
        d_90001334_cnt/bill_cnt dish_90001334_bill_rate,
        d_90001438_cnt/bill_cnt dish_90001438_bill_rate,
        d_90001467_cnt/bill_cnt dish_90001467_bill_rate,
        d_90001481_cnt/bill_cnt dish_90001481_bill_rate,
        d_90001519_cnt/bill_cnt dish_90001519_bill_rate,
        d_90001521_cnt/bill_cnt dish_90001521_bill_rate,
        d_90001584_cnt/bill_cnt dish_90001584_bill_rate,
        d_90001639_cnt/bill_cnt dish_90001639_bill_rate,
        d_90001772_cnt/bill_cnt dish_90001772_bill_rate,
        d_90001956_cnt/bill_cnt dish_90001956_bill_rate,
        d_90002080_cnt/bill_cnt dish_90002080_bill_rate,
        d_90002228_cnt/bill_cnt dish_90002228_bill_rate,
        d_90002234_cnt/bill_cnt dish_90002234_bill_rate,
        d_90002298_cnt/bill_cnt dish_90002298_bill_rate,
        d_90003355_cnt/bill_cnt dish_90003355_bill_rate,
        d_90003389_cnt/bill_cnt dish_90003389_bill_rate,
        d_90004046_cnt/bill_cnt dish_90004046_bill_rate,
        d_90004208_cnt/bill_cnt dish_90004208_bill_rate,
        d_90004584_cnt/bill_cnt dish_90004584_bill_rate,
        d_90004615_cnt/bill_cnt dish_90004615_bill_rate,
        d_90004616_cnt/bill_cnt dish_90004616_bill_rate,
        d_90004681_cnt/bill_cnt dish_90004681_bill_rate,
        d_90004963_cnt/bill_cnt dish_90004963_bill_rate,
        d_90004965_cnt/bill_cnt dish_90004965_bill_rate,
        d_90004966_cnt/bill_cnt dish_90004966_bill_rate,
        d_90004967_cnt/bill_cnt dish_90004967_bill_rate,
        d_90004968_cnt/bill_cnt dish_90004968_bill_rate,
        d_90004969_cnt/bill_cnt dish_90004969_bill_rate,
        d_90004970_cnt/bill_cnt dish_90004970_bill_rate,
        d_90004971_cnt/bill_cnt dish_90004971_bill_rate,
        d_90004973_cnt/bill_cnt dish_90004973_bill_rate,
        d_90004974_cnt/bill_cnt dish_90004974_bill_rate,
        d_90005028_cnt/bill_cnt dish_90005028_bill_rate,
        d_90005032_cnt/bill_cnt dish_90005032_bill_rate,
        d_90005063_cnt/bill_cnt dish_90005063_bill_rate,
        d_90005071_cnt/bill_cnt dish_90005071_bill_rate,
        d_90005346_cnt/bill_cnt dish_90005346_bill_rate,
        d_90005350_cnt/bill_cnt dish_90005350_bill_rate,
        d_90005351_cnt/bill_cnt dish_90005351_bill_rate,
        d_90005359_cnt/bill_cnt dish_90005359_bill_rate,
        d_90005360_cnt/bill_cnt dish_90005360_bill_rate,
        d_90005361_cnt/bill_cnt dish_90005361_bill_rate,
        d_90005422_cnt/bill_cnt dish_90005422_bill_rate,
        d_90005424_cnt/bill_cnt dish_90005424_bill_rate,
        d_90005425_cnt/bill_cnt dish_90005425_bill_rate,
        d_90005589_cnt/bill_cnt dish_90005589_bill_rate,
        d_90005687_cnt/bill_cnt dish_90005687_bill_rate,
        d_90005958_cnt/bill_cnt dish_90005958_bill_rate,
        d_90006008_cnt/bill_cnt dish_90006008_bill_rate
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
'd_13020019', dish_13020019_bill_rate,
  'd_13020032', dish_13020032_bill_rate,
  'd_13020034', dish_13020034_bill_rate,
  'd_13020038', dish_13020038_bill_rate,
  'd_13020065', dish_13020065_bill_rate,
  'd_13020133', dish_13020133_bill_rate,
  'd_13020148', dish_13020148_bill_rate,
  'd_13020219', dish_13020219_bill_rate,
  'd_13020227', dish_13020227_bill_rate,
  'd_13020269', dish_13020269_bill_rate,
  'd_13020365', dish_13020365_bill_rate,
  'd_13020366', dish_13020366_bill_rate,
  'd_13020367', dish_13020367_bill_rate,
  'd_13020384', dish_13020384_bill_rate,
  'd_13020394', dish_13020394_bill_rate,
  'd_13020396', dish_13020396_bill_rate,
  'd_13020495', dish_13020495_bill_rate,
  'd_13040001', dish_13040001_bill_rate,
  'd_13040002', dish_13040002_bill_rate,
  'd_13040003', dish_13040003_bill_rate,
  'd_13040010', dish_13040010_bill_rate,
  'd_13040017', dish_13040017_bill_rate,
  'd_13040025', dish_13040025_bill_rate,
  'd_13040033', dish_13040033_bill_rate,
  'd_13040037', dish_13040037_bill_rate,
  'd_13040060', dish_13040060_bill_rate,
  'd_13040077', dish_13040077_bill_rate,
  'd_13040105', dish_13040105_bill_rate,
  'd_13040274', dish_13040274_bill_rate,
  'd_13040284', dish_13040284_bill_rate,
  'd_13040320', dish_13040320_bill_rate,
  'd_13070002', dish_13070002_bill_rate,
  'd_70000588', dish_70000588_bill_rate,
  'd_70000621', dish_70000621_bill_rate,
  'd_70000622', dish_70000622_bill_rate,
  'd_70000719', dish_70000719_bill_rate,
  'd_70000720', dish_70000720_bill_rate,
  'd_70000745', dish_70000745_bill_rate,
  'd_70000773', dish_70000773_bill_rate,
  'd_70000776', dish_70000776_bill_rate,
  'd_70000777', dish_70000777_bill_rate,
  'd_70000824', dish_70000824_bill_rate,
  'd_70000834', dish_70000834_bill_rate,
  'd_70000954', dish_70000954_bill_rate,
  'd_70000993', dish_70000993_bill_rate,
  'd_70001180', dish_70001180_bill_rate,
  'd_70001467', dish_70001467_bill_rate,
  'd_70001796', dish_70001796_bill_rate,
  'd_90000094', dish_90000094_bill_rate,
  'd_90000795', dish_90000795_bill_rate,
  'd_90000821', dish_90000821_bill_rate,
  'd_90001296', dish_90001296_bill_rate,
  'd_90001334', dish_90001334_bill_rate,
  'd_90001438', dish_90001438_bill_rate,
  'd_90001467', dish_90001467_bill_rate,
  'd_90001481', dish_90001481_bill_rate,
  'd_90001519', dish_90001519_bill_rate,
  'd_90001521', dish_90001521_bill_rate,
  'd_90001584', dish_90001584_bill_rate,
  'd_90001639', dish_90001639_bill_rate,
  'd_90001772', dish_90001772_bill_rate,
  'd_90001956', dish_90001956_bill_rate,
  'd_90002080', dish_90002080_bill_rate,
  'd_90002228', dish_90002228_bill_rate,
  'd_90002234', dish_90002234_bill_rate,
  'd_90002298', dish_90002298_bill_rate,
  'd_90003355', dish_90003355_bill_rate,
  'd_90003389', dish_90003389_bill_rate,
  'd_90004046', dish_90004046_bill_rate,
  'd_90004208', dish_90004208_bill_rate,
  'd_90004584', dish_90004584_bill_rate,
  'd_90004615', dish_90004615_bill_rate,
  'd_90004616', dish_90004616_bill_rate,
  'd_90004681', dish_90004681_bill_rate,
  'd_90004963', dish_90004963_bill_rate,
  'd_90004965', dish_90004965_bill_rate,
  'd_90004966', dish_90004966_bill_rate,
  'd_90004967', dish_90004967_bill_rate,
  'd_90004968', dish_90004968_bill_rate,
  'd_90004969', dish_90004969_bill_rate,
  'd_90004970', dish_90004970_bill_rate,
  'd_90004971', dish_90004971_bill_rate,
  'd_90004973', dish_90004973_bill_rate,
  'd_90004974', dish_90004974_bill_rate,
  'd_90005028', dish_90005028_bill_rate,
  'd_90005032', dish_90005032_bill_rate,
  'd_90005063', dish_90005063_bill_rate,
  'd_90005071', dish_90005071_bill_rate,
  'd_90005346', dish_90005346_bill_rate,
  'd_90005350', dish_90005350_bill_rate,
  'd_90005351', dish_90005351_bill_rate,
  'd_90005359', dish_90005359_bill_rate,
  'd_90005360', dish_90005360_bill_rate,
  'd_90005361', dish_90005361_bill_rate,
  'd_90005422', dish_90005422_bill_rate,
  'd_90005424', dish_90005424_bill_rate,
  'd_90005425', dish_90005425_bill_rate,
  'd_90005589', dish_90005589_bill_rate,
  'd_90005687', dish_90005687_bill_rate,
  'd_90005958', dish_90005958_bill_rate,
  'd_90006008', dish_90006008_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

