--@exclude_input=alg_prd.ads_alg_dish_recommend_base_data_history_agg_df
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
'd_03010013', dish_03010013_bill_rate,
'd_03010015', dish_03010015_bill_rate,
'd_03010143', dish_03010143_bill_rate,
'd_09010009', dish_09010009_bill_rate,
'd_09010019', dish_09010019_bill_rate,
'd_09010206', dish_09010206_bill_rate,
'd_09010232', dish_09010232_bill_rate,
'd_09010311', dish_09010311_bill_rate,
'd_09010347', dish_09010347_bill_rate,
'd_09010359', dish_09010359_bill_rate,
'd_09010361', dish_09010361_bill_rate,
'd_09010368', dish_09010368_bill_rate,
'd_09010414', dish_09010414_bill_rate,
'd_09010440', dish_09010440_bill_rate,
'd_09010501', dish_09010501_bill_rate,
'd_09020517', dish_09020517_bill_rate,
'd_09040075', dish_09040075_bill_rate,
'd_09040367', dish_09040367_bill_rate,
'd_14010366', dish_14010366_bill_rate,
'd_70000290', dish_70000290_bill_rate,
'd_70000330', dish_70000330_bill_rate,
'd_70000584', dish_70000584_bill_rate,
'd_70000810', dish_70000810_bill_rate,
'd_70001005', dish_70001005_bill_rate,
'd_70001182', dish_70001182_bill_rate,
'd_70001183', dish_70001183_bill_rate,
'd_70002338', dish_70002338_bill_rate,
'd_70002347', dish_70002347_bill_rate,
'd_70002374', dish_70002374_bill_rate,
'd_90000412', dish_90000412_bill_rate,
'd_90000427', dish_90000427_bill_rate,
'd_90000483', dish_90000483_bill_rate,
'd_90000484', dish_90000484_bill_rate,
'd_90000699', dish_90000699_bill_rate,
'd_90000710', dish_90000710_bill_rate,
'd_90000865', dish_90000865_bill_rate,
'd_90000933', dish_90000933_bill_rate,
'd_90001015', dish_90001015_bill_rate,
'd_90001027', dish_90001027_bill_rate,
'd_90001048', dish_90001048_bill_rate,
'd_90001093', dish_90001093_bill_rate,
'd_90001133', dish_90001133_bill_rate,
'd_90001281', dish_90001281_bill_rate,
'd_90001423', dish_90001423_bill_rate,
'd_90001779', dish_90001779_bill_rate,
'd_90001875', dish_90001875_bill_rate,
'd_90002005', dish_90002005_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002079', dish_90002079_bill_rate,
'd_90002353', dish_90002353_bill_rate,
'd_90003288', dish_90003288_bill_rate,
'd_90003425', dish_90003425_bill_rate,
'd_90003509', dish_90003509_bill_rate,
'd_90003698', dish_90003698_bill_rate,
'd_90003775', dish_90003775_bill_rate,
'd_90003816', dish_90003816_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003945', dish_90003945_bill_rate,
'd_90003949', dish_90003949_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004062', dish_90004062_bill_rate,
'd_90004103', dish_90004103_bill_rate,
'd_90004108', dish_90004108_bill_rate,
'd_90004203', dish_90004203_bill_rate,
'd_90004269', dish_90004269_bill_rate,
'd_90004292', dish_90004292_bill_rate,
'd_90004348', dish_90004348_bill_rate,
'd_90004393', dish_90004393_bill_rate,
'd_90004504', dish_90004504_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004658', dish_90004658_bill_rate,
'd_90004659', dish_90004659_bill_rate,
'd_90004669', dish_90004669_bill_rate,
'd_90004774', dish_90004774_bill_rate,
'd_90004777', dish_90004777_bill_rate,
'd_90004806', dish_90004806_bill_rate,
'd_90004869', dish_90004869_bill_rate,
'd_90004884', dish_90004884_bill_rate,
'd_90004930', dish_90004930_bill_rate,
'd_90004931', dish_90004931_bill_rate,
'd_90004932', dish_90004932_bill_rate,
'd_90004982', dish_90004982_bill_rate,
'd_90005047', dish_90005047_bill_rate,
'd_90005107', dish_90005107_bill_rate,
'd_90005108', dish_90005108_bill_rate,
'd_90005116', dish_90005116_bill_rate,
'd_90005119', dish_90005119_bill_rate,
'd_90005124', dish_90005124_bill_rate,
'd_90005125', dish_90005125_bill_rate,
'd_90005126', dish_90005126_bill_rate,
'd_90005127', dish_90005127_bill_rate,
'd_90005129', dish_90005129_bill_rate,
'd_90005130', dish_90005130_bill_rate,
'd_90005131', dish_90005131_bill_rate,
'd_90005188', dish_90005188_bill_rate,
'd_90005249', dish_90005249_bill_rate,
'd_90005262', dish_90005262_bill_rate,
'd_90005342', dish_90005342_bill_rate,
'd_90005383', dish_90005383_bill_rate,
'd_90005386', dish_90005386_bill_rate,
'd_90005448', dish_90005448_bill_rate,
'd_90005459', dish_90005459_bill_rate,
'd_90005460', dish_90005460_bill_rate,
'd_90005461', dish_90005461_bill_rate,
'd_90005505', dish_90005505_bill_rate,
'd_90005519', dish_90005519_bill_rate,
'd_90005520', dish_90005520_bill_rate,
'd_90005526', dish_90005526_bill_rate,
'd_90005531', dish_90005531_bill_rate,
'd_90005533', dish_90005533_bill_rate,
'd_90005534', dish_90005534_bill_rate,
'd_90005591', dish_90005591_bill_rate,
'd_90005593', dish_90005593_bill_rate,
'd_90005595', dish_90005595_bill_rate,
'd_90005618', dish_90005618_bill_rate,
'd_90005620', dish_90005620_bill_rate,
'd_90005621', dish_90005621_bill_rate,
'd_90005631', dish_90005631_bill_rate,
'd_90005635', dish_90005635_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005679', dish_90005679_bill_rate,
'd_90005703', dish_90005703_bill_rate,
'd_90005728', dish_90005728_bill_rate,
'd_90005789', dish_90005789_bill_rate,
'd_90005832', dish_90005832_bill_rate,
'd_90005907', dish_90005907_bill_rate,
'd_90005910', dish_90005910_bill_rate,
'd_90005913', dish_90005913_bill_rate,
'd_90005919', dish_90005919_bill_rate,
'd_90005931', dish_90005931_bill_rate,
'd_90005933', dish_90005933_bill_rate,
'd_90005971', dish_90005971_bill_rate,
'd_90005998', dish_90005998_bill_rate,
'd_90006241', dish_90006241_bill_rate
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
'd_03010013', dish_03010013_bill_rate,
'd_03010015', dish_03010015_bill_rate,
'd_03010143', dish_03010143_bill_rate,
'd_09010009', dish_09010009_bill_rate,
'd_09010019', dish_09010019_bill_rate,
'd_09010206', dish_09010206_bill_rate,
'd_09010232', dish_09010232_bill_rate,
'd_09010311', dish_09010311_bill_rate,
'd_09010347', dish_09010347_bill_rate,
'd_09010359', dish_09010359_bill_rate,
'd_09010361', dish_09010361_bill_rate,
'd_09010368', dish_09010368_bill_rate,
'd_09010414', dish_09010414_bill_rate,
'd_09010440', dish_09010440_bill_rate,
'd_09010501', dish_09010501_bill_rate,
'd_09020517', dish_09020517_bill_rate,
'd_09040075', dish_09040075_bill_rate,
'd_09040367', dish_09040367_bill_rate,
'd_14010366', dish_14010366_bill_rate,
'd_70000290', dish_70000290_bill_rate,
'd_70000330', dish_70000330_bill_rate,
'd_70000584', dish_70000584_bill_rate,
'd_70000810', dish_70000810_bill_rate,
'd_70001005', dish_70001005_bill_rate,
'd_70001182', dish_70001182_bill_rate,
'd_70001183', dish_70001183_bill_rate,
'd_70002338', dish_70002338_bill_rate,
'd_70002347', dish_70002347_bill_rate,
'd_70002374', dish_70002374_bill_rate,
'd_90000412', dish_90000412_bill_rate,
'd_90000427', dish_90000427_bill_rate,
'd_90000483', dish_90000483_bill_rate,
'd_90000484', dish_90000484_bill_rate,
'd_90000699', dish_90000699_bill_rate,
'd_90000710', dish_90000710_bill_rate,
'd_90000865', dish_90000865_bill_rate,
'd_90000933', dish_90000933_bill_rate,
'd_90001015', dish_90001015_bill_rate,
'd_90001027', dish_90001027_bill_rate,
'd_90001048', dish_90001048_bill_rate,
'd_90001093', dish_90001093_bill_rate,
'd_90001133', dish_90001133_bill_rate,
'd_90001281', dish_90001281_bill_rate,
'd_90001423', dish_90001423_bill_rate,
'd_90001779', dish_90001779_bill_rate,
'd_90001875', dish_90001875_bill_rate,
'd_90002005', dish_90002005_bill_rate,
'd_90002013', dish_90002013_bill_rate,
'd_90002079', dish_90002079_bill_rate,
'd_90002353', dish_90002353_bill_rate,
'd_90003288', dish_90003288_bill_rate,
'd_90003425', dish_90003425_bill_rate,
'd_90003509', dish_90003509_bill_rate,
'd_90003698', dish_90003698_bill_rate,
'd_90003775', dish_90003775_bill_rate,
'd_90003816', dish_90003816_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003945', dish_90003945_bill_rate,
'd_90003949', dish_90003949_bill_rate,
'd_90003977', dish_90003977_bill_rate,
'd_90003978', dish_90003978_bill_rate,
'd_90004062', dish_90004062_bill_rate,
'd_90004103', dish_90004103_bill_rate,
'd_90004108', dish_90004108_bill_rate,
'd_90004203', dish_90004203_bill_rate,
'd_90004269', dish_90004269_bill_rate,
'd_90004292', dish_90004292_bill_rate,
'd_90004348', dish_90004348_bill_rate,
'd_90004393', dish_90004393_bill_rate,
'd_90004504', dish_90004504_bill_rate,
'd_90004507', dish_90004507_bill_rate,
'd_90004658', dish_90004658_bill_rate,
'd_90004659', dish_90004659_bill_rate,
'd_90004669', dish_90004669_bill_rate,
'd_90004774', dish_90004774_bill_rate,
'd_90004777', dish_90004777_bill_rate,
'd_90004806', dish_90004806_bill_rate,
'd_90004869', dish_90004869_bill_rate,
'd_90004884', dish_90004884_bill_rate,
'd_90004930', dish_90004930_bill_rate,
'd_90004931', dish_90004931_bill_rate,
'd_90004932', dish_90004932_bill_rate,
'd_90004982', dish_90004982_bill_rate,
'd_90005047', dish_90005047_bill_rate,
'd_90005107', dish_90005107_bill_rate,
'd_90005108', dish_90005108_bill_rate,
'd_90005116', dish_90005116_bill_rate,
'd_90005119', dish_90005119_bill_rate,
'd_90005124', dish_90005124_bill_rate,
'd_90005125', dish_90005125_bill_rate,
'd_90005126', dish_90005126_bill_rate,
'd_90005127', dish_90005127_bill_rate,
'd_90005129', dish_90005129_bill_rate,
'd_90005130', dish_90005130_bill_rate,
'd_90005131', dish_90005131_bill_rate,
'd_90005188', dish_90005188_bill_rate,
'd_90005249', dish_90005249_bill_rate,
'd_90005262', dish_90005262_bill_rate,
'd_90005342', dish_90005342_bill_rate,
'd_90005383', dish_90005383_bill_rate,
'd_90005386', dish_90005386_bill_rate,
'd_90005448', dish_90005448_bill_rate,
'd_90005459', dish_90005459_bill_rate,
'd_90005460', dish_90005460_bill_rate,
'd_90005461', dish_90005461_bill_rate,
'd_90005505', dish_90005505_bill_rate,
'd_90005519', dish_90005519_bill_rate,
'd_90005520', dish_90005520_bill_rate,
'd_90005526', dish_90005526_bill_rate,
'd_90005531', dish_90005531_bill_rate,
'd_90005533', dish_90005533_bill_rate,
'd_90005534', dish_90005534_bill_rate,
'd_90005591', dish_90005591_bill_rate,
'd_90005593', dish_90005593_bill_rate,
'd_90005595', dish_90005595_bill_rate,
'd_90005618', dish_90005618_bill_rate,
'd_90005620', dish_90005620_bill_rate,
'd_90005621', dish_90005621_bill_rate,
'd_90005631', dish_90005631_bill_rate,
'd_90005635', dish_90005635_bill_rate,
'd_90005659', dish_90005659_bill_rate,
'd_90005679', dish_90005679_bill_rate,
'd_90005703', dish_90005703_bill_rate,
'd_90005728', dish_90005728_bill_rate,
'd_90005789', dish_90005789_bill_rate,
'd_90005832', dish_90005832_bill_rate,
'd_90005907', dish_90005907_bill_rate,
'd_90005910', dish_90005910_bill_rate,
'd_90005913', dish_90005913_bill_rate,
'd_90005919', dish_90005919_bill_rate,
'd_90005931', dish_90005931_bill_rate,
'd_90005933', dish_90005933_bill_rate,
'd_90005971', dish_90005971_bill_rate,
'd_90005998', dish_90005998_bill_rate,
'd_90006241', dish_90006241_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

