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
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

