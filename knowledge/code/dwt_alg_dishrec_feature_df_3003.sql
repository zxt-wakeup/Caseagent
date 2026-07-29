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
        d_03010019_cnt/bill_cnt dish_03010019_bill_rate,
        d_03010143_cnt/bill_cnt dish_03010143_bill_rate,
        d_09040049_cnt/bill_cnt dish_09040049_bill_rate,
        d_09040051_cnt/bill_cnt dish_09040051_bill_rate,
        d_09040151_cnt/bill_cnt dish_09040151_bill_rate,
        d_09040197_cnt/bill_cnt dish_09040197_bill_rate,
        d_09060100_cnt/bill_cnt dish_09060100_bill_rate,
        d_70002338_cnt/bill_cnt dish_70002338_bill_rate,
        d_90001517_cnt/bill_cnt dish_90001517_bill_rate,
        d_90003259_cnt/bill_cnt dish_90003259_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003943_cnt/bill_cnt dish_90003943_bill_rate,
        d_90003985_cnt/bill_cnt dish_90003985_bill_rate,
        d_90004071_cnt/bill_cnt dish_90004071_bill_rate,
        d_90004578_cnt/bill_cnt dish_90004578_bill_rate,
        d_90004631_cnt/bill_cnt dish_90004631_bill_rate,
        d_90005838_cnt/bill_cnt dish_90005838_bill_rate,
        d_90005986_cnt/bill_cnt dish_90005986_bill_rate,
        d_90005993_cnt/bill_cnt dish_90005993_bill_rate,
        d_90005995_cnt/bill_cnt dish_90005995_bill_rate,
        d_90005998_cnt/bill_cnt dish_90005998_bill_rate,
        d_90006003_cnt/bill_cnt dish_90006003_bill_rate,
        d_90006006_cnt/bill_cnt dish_90006006_bill_rate,
        d_90006007_cnt/bill_cnt dish_90006007_bill_rate,
        d_90006011_cnt/bill_cnt dish_90006011_bill_rate,
        d_90006014_cnt/bill_cnt dish_90006014_bill_rate,
        d_90006016_cnt/bill_cnt dish_90006016_bill_rate,
        d_90006017_cnt/bill_cnt dish_90006017_bill_rate,
        d_90006019_cnt/bill_cnt dish_90006019_bill_rate,
        d_90006024_cnt/bill_cnt dish_90006024_bill_rate,
        d_90006025_cnt/bill_cnt dish_90006025_bill_rate,
        d_90006026_cnt/bill_cnt dish_90006026_bill_rate,
        d_90006028_cnt/bill_cnt dish_90006028_bill_rate,
        d_90006029_cnt/bill_cnt dish_90006029_bill_rate,
        d_90006030_cnt/bill_cnt dish_90006030_bill_rate,
        d_90006031_cnt/bill_cnt dish_90006031_bill_rate,
        d_90006032_cnt/bill_cnt dish_90006032_bill_rate,
        d_90006033_cnt/bill_cnt dish_90006033_bill_rate,
        d_90006034_cnt/bill_cnt dish_90006034_bill_rate,
        d_90006055_cnt/bill_cnt dish_90006055_bill_rate,
        d_90006175_cnt/bill_cnt dish_90006175_bill_rate,
        d_90006242_cnt/bill_cnt dish_90006242_bill_rate,
        d_90006319_cnt/bill_cnt dish_90006319_bill_rate,
        d_01060061_cnt/bill_cnt dish_01060061_bill_rate,
        d_01060064_cnt/bill_cnt dish_01060064_bill_rate,
        d_01060235_cnt/bill_cnt dish_01060235_bill_rate,
        d_70002027_cnt/bill_cnt dish_70002027_bill_rate,
        d_90000338_cnt/bill_cnt dish_90000338_bill_rate,
        d_90001645_cnt/bill_cnt dish_90001645_bill_rate,
        d_90001947_cnt/bill_cnt dish_90001947_bill_rate,
        d_90002360_cnt/bill_cnt dish_90002360_bill_rate,
        d_90003502_cnt/bill_cnt dish_90003502_bill_rate,
        d_90003856_cnt/bill_cnt dish_90003856_bill_rate,
        d_90003885_cnt/bill_cnt dish_90003885_bill_rate,
        d_90003956_cnt/bill_cnt dish_90003956_bill_rate,
        d_90004263_cnt/bill_cnt dish_90004263_bill_rate,
        d_90004492_cnt/bill_cnt dish_90004492_bill_rate,
        d_90004504_cnt/bill_cnt dish_90004504_bill_rate,
        d_90004569_cnt/bill_cnt dish_90004569_bill_rate,
        d_90004644_cnt/bill_cnt dish_90004644_bill_rate,
        d_90004675_cnt/bill_cnt dish_90004675_bill_rate,
        d_90005501_cnt/bill_cnt dish_90005501_bill_rate,
        d_90005526_cnt/bill_cnt dish_90005526_bill_rate,
        d_90005733_cnt/bill_cnt dish_90005733_bill_rate,
        d_90005749_cnt/bill_cnt dish_90005749_bill_rate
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
'd_03010019', dish_03010019_bill_rate,
'd_03010143', dish_03010143_bill_rate,
'd_09040049', dish_09040049_bill_rate,
'd_09040051', dish_09040051_bill_rate,
'd_09040151', dish_09040151_bill_rate,
'd_09040197', dish_09040197_bill_rate,
'd_09060100', dish_09060100_bill_rate,
'd_70002338', dish_70002338_bill_rate,
'd_90001517', dish_90001517_bill_rate,
'd_90003259', dish_90003259_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003943', dish_90003943_bill_rate,
'd_90003985', dish_90003985_bill_rate,
'd_90004071', dish_90004071_bill_rate,
'd_90004578', dish_90004578_bill_rate,
'd_90004631', dish_90004631_bill_rate,
'd_90005838', dish_90005838_bill_rate,
'd_90005986', dish_90005986_bill_rate,
'd_90005993', dish_90005993_bill_rate,
'd_90005995', dish_90005995_bill_rate,
'd_90005998', dish_90005998_bill_rate,
'd_90006003', dish_90006003_bill_rate,
'd_90006006', dish_90006006_bill_rate,
'd_90006007', dish_90006007_bill_rate,
'd_90006011', dish_90006011_bill_rate,
'd_90006014', dish_90006014_bill_rate,
'd_90006016', dish_90006016_bill_rate,
'd_90006017', dish_90006017_bill_rate,
'd_90006019', dish_90006019_bill_rate,
'd_90006024', dish_90006024_bill_rate,
'd_90006025', dish_90006025_bill_rate,
'd_90006026', dish_90006026_bill_rate,
'd_90006028', dish_90006028_bill_rate,
'd_90006029', dish_90006029_bill_rate,
'd_90006030', dish_90006030_bill_rate,
'd_90006031', dish_90006031_bill_rate,
'd_90006032', dish_90006032_bill_rate,
'd_90006033', dish_90006033_bill_rate,
'd_90006034', dish_90006034_bill_rate,
'd_90006055', dish_90006055_bill_rate,
'd_90006175', dish_90006175_bill_rate,
'd_90006242', dish_90006242_bill_rate,
'd_90006319', dish_90006319_bill_rate,
'd_01060061', dish_01060061_bill_rate,
'd_01060064', dish_01060064_bill_rate,
'd_01060235', dish_01060235_bill_rate,
'd_70002027', dish_70002027_bill_rate,
'd_90000338', dish_90000338_bill_rate,
'd_90001645', dish_90001645_bill_rate,
'd_90001947', dish_90001947_bill_rate,
'd_90002360', dish_90002360_bill_rate,
'd_90003502', dish_90003502_bill_rate,
'd_90003856', dish_90003856_bill_rate,
'd_90003885', dish_90003885_bill_rate,
'd_90003956', dish_90003956_bill_rate,
'd_90004263', dish_90004263_bill_rate,
'd_90004492', dish_90004492_bill_rate,
'd_90004504', dish_90004504_bill_rate,
'd_90004569', dish_90004569_bill_rate,
'd_90004644', dish_90004644_bill_rate,
'd_90004675', dish_90004675_bill_rate,
'd_90005501', dish_90005501_bill_rate,
'd_90005526', dish_90005526_bill_rate,
'd_90005733', dish_90005733_bill_rate,
'd_90005749', dish_90005749_bill_rate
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
        d_03010019_cnt/bill_cnt dish_03010019_bill_rate,
        d_03010143_cnt/bill_cnt dish_03010143_bill_rate,
        d_09040049_cnt/bill_cnt dish_09040049_bill_rate,
        d_09040051_cnt/bill_cnt dish_09040051_bill_rate,
        d_09040151_cnt/bill_cnt dish_09040151_bill_rate,
        d_09040197_cnt/bill_cnt dish_09040197_bill_rate,
        d_09060100_cnt/bill_cnt dish_09060100_bill_rate,
        d_70002338_cnt/bill_cnt dish_70002338_bill_rate,
        d_90001517_cnt/bill_cnt dish_90001517_bill_rate,
        d_90003259_cnt/bill_cnt dish_90003259_bill_rate,
        d_90003886_cnt/bill_cnt dish_90003886_bill_rate,
        d_90003943_cnt/bill_cnt dish_90003943_bill_rate,
        d_90003985_cnt/bill_cnt dish_90003985_bill_rate,
        d_90004071_cnt/bill_cnt dish_90004071_bill_rate,
        d_90004578_cnt/bill_cnt dish_90004578_bill_rate,
        d_90004631_cnt/bill_cnt dish_90004631_bill_rate,
        d_90005838_cnt/bill_cnt dish_90005838_bill_rate,
        d_90005986_cnt/bill_cnt dish_90005986_bill_rate,
        d_90005993_cnt/bill_cnt dish_90005993_bill_rate,
        d_90005995_cnt/bill_cnt dish_90005995_bill_rate,
        d_90005998_cnt/bill_cnt dish_90005998_bill_rate,
        d_90006003_cnt/bill_cnt dish_90006003_bill_rate,
        d_90006006_cnt/bill_cnt dish_90006006_bill_rate,
        d_90006007_cnt/bill_cnt dish_90006007_bill_rate,
        d_90006011_cnt/bill_cnt dish_90006011_bill_rate,
        d_90006014_cnt/bill_cnt dish_90006014_bill_rate,
        d_90006016_cnt/bill_cnt dish_90006016_bill_rate,
        d_90006017_cnt/bill_cnt dish_90006017_bill_rate,
        d_90006019_cnt/bill_cnt dish_90006019_bill_rate,
        d_90006024_cnt/bill_cnt dish_90006024_bill_rate,
        d_90006025_cnt/bill_cnt dish_90006025_bill_rate,
        d_90006026_cnt/bill_cnt dish_90006026_bill_rate,
        d_90006028_cnt/bill_cnt dish_90006028_bill_rate,
        d_90006029_cnt/bill_cnt dish_90006029_bill_rate,
        d_90006030_cnt/bill_cnt dish_90006030_bill_rate,
        d_90006031_cnt/bill_cnt dish_90006031_bill_rate,
        d_90006032_cnt/bill_cnt dish_90006032_bill_rate,
        d_90006033_cnt/bill_cnt dish_90006033_bill_rate,
        d_90006034_cnt/bill_cnt dish_90006034_bill_rate,
        d_90006055_cnt/bill_cnt dish_90006055_bill_rate,
        d_90006175_cnt/bill_cnt dish_90006175_bill_rate,
        d_90006242_cnt/bill_cnt dish_90006242_bill_rate,
        d_90006319_cnt/bill_cnt dish_90006319_bill_rate,
        d_01060061_cnt/bill_cnt dish_01060061_bill_rate,
        d_01060064_cnt/bill_cnt dish_01060064_bill_rate,
        d_01060235_cnt/bill_cnt dish_01060235_bill_rate,
        d_70002027_cnt/bill_cnt dish_70002027_bill_rate,
        d_90000338_cnt/bill_cnt dish_90000338_bill_rate,
        d_90001645_cnt/bill_cnt dish_90001645_bill_rate,
        d_90001947_cnt/bill_cnt dish_90001947_bill_rate,
        d_90002360_cnt/bill_cnt dish_90002360_bill_rate,
        d_90003502_cnt/bill_cnt dish_90003502_bill_rate,
        d_90003856_cnt/bill_cnt dish_90003856_bill_rate,
        d_90003885_cnt/bill_cnt dish_90003885_bill_rate,
        d_90003956_cnt/bill_cnt dish_90003956_bill_rate,
        d_90004263_cnt/bill_cnt dish_90004263_bill_rate,
        d_90004492_cnt/bill_cnt dish_90004492_bill_rate,
        d_90004504_cnt/bill_cnt dish_90004504_bill_rate,
        d_90004569_cnt/bill_cnt dish_90004569_bill_rate,
        d_90004644_cnt/bill_cnt dish_90004644_bill_rate,
        d_90004675_cnt/bill_cnt dish_90004675_bill_rate,
        d_90005501_cnt/bill_cnt dish_90005501_bill_rate,
        d_90005526_cnt/bill_cnt dish_90005526_bill_rate,
        d_90005733_cnt/bill_cnt dish_90005733_bill_rate,
        d_90005749_cnt/bill_cnt dish_90005749_bill_rate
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
'd_03010019', dish_03010019_bill_rate,
'd_03010143', dish_03010143_bill_rate,
'd_09040049', dish_09040049_bill_rate,
'd_09040051', dish_09040051_bill_rate,
'd_09040151', dish_09040151_bill_rate,
'd_09040197', dish_09040197_bill_rate,
'd_09060100', dish_09060100_bill_rate,
'd_70002338', dish_70002338_bill_rate,
'd_90001517', dish_90001517_bill_rate,
'd_90003259', dish_90003259_bill_rate,
'd_90003886', dish_90003886_bill_rate,
'd_90003943', dish_90003943_bill_rate,
'd_90003985', dish_90003985_bill_rate,
'd_90004071', dish_90004071_bill_rate,
'd_90004578', dish_90004578_bill_rate,
'd_90004631', dish_90004631_bill_rate,
'd_90005838', dish_90005838_bill_rate,
'd_90005986', dish_90005986_bill_rate,
'd_90005993', dish_90005993_bill_rate,
'd_90005995', dish_90005995_bill_rate,
'd_90005998', dish_90005998_bill_rate,
'd_90006003', dish_90006003_bill_rate,
'd_90006006', dish_90006006_bill_rate,
'd_90006007', dish_90006007_bill_rate,
'd_90006011', dish_90006011_bill_rate,
'd_90006014', dish_90006014_bill_rate,
'd_90006016', dish_90006016_bill_rate,
'd_90006017', dish_90006017_bill_rate,
'd_90006019', dish_90006019_bill_rate,
'd_90006024', dish_90006024_bill_rate,
'd_90006025', dish_90006025_bill_rate,
'd_90006026', dish_90006026_bill_rate,
'd_90006028', dish_90006028_bill_rate,
'd_90006029', dish_90006029_bill_rate,
'd_90006030', dish_90006030_bill_rate,
'd_90006031', dish_90006031_bill_rate,
'd_90006032', dish_90006032_bill_rate,
'd_90006033', dish_90006033_bill_rate,
'd_90006034', dish_90006034_bill_rate,
'd_90006055', dish_90006055_bill_rate,
'd_90006175', dish_90006175_bill_rate,
'd_90006242', dish_90006242_bill_rate,
'd_90006319', dish_90006319_bill_rate,
'd_01060061', dish_01060061_bill_rate,
'd_01060064', dish_01060064_bill_rate,
'd_01060235', dish_01060235_bill_rate,
'd_70002027', dish_70002027_bill_rate,
'd_90000338', dish_90000338_bill_rate,
'd_90001645', dish_90001645_bill_rate,
'd_90001947', dish_90001947_bill_rate,
'd_90002360', dish_90002360_bill_rate,
'd_90003502', dish_90003502_bill_rate,
'd_90003856', dish_90003856_bill_rate,
'd_90003885', dish_90003885_bill_rate,
'd_90003956', dish_90003956_bill_rate,
'd_90004263', dish_90004263_bill_rate,
'd_90004492', dish_90004492_bill_rate,
'd_90004504', dish_90004504_bill_rate,
'd_90004569', dish_90004569_bill_rate,
'd_90004644', dish_90004644_bill_rate,
'd_90004675', dish_90004675_bill_rate,
'd_90005501', dish_90005501_bill_rate,
'd_90005526', dish_90005526_bill_rate,
'd_90005733', dish_90005733_bill_rate,
'd_90005749', dish_90005749_bill_rate
    )) AS dish_feature
FROM 
base a 
LEFT JOIN mbr_feature b ON a.mbr_id=b.mbr_id_t1
LEFT JOIN history_feature c ON a.mbr_id=c.mbr_id_t3
;

