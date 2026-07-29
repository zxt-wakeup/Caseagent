--@exclude_output=alg_prd.dwt_alg_mbrcls_feature_df
--odps sql 
--********************************************************************--
--创建时间:2025-08-07 14:59:09
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
----------------------------------------------- 3003 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3003, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3003'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
    )t1
    where nvl(mbr_id,'')!=''
    GROUP BY t1.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id ,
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
)

SELECT 
  t1.mbr_id,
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
      
      -- 所有 dish_xxx_bill_rate 列
 'd_0', dish_03010019_bill_rate,
'd_1', dish_03010143_bill_rate,
'd_2', dish_09040049_bill_rate,
'd_3', dish_09040051_bill_rate,
'd_4', dish_09040151_bill_rate,
'd_5', dish_09040197_bill_rate,
'd_6', dish_09060100_bill_rate,
'd_7', dish_70002338_bill_rate,
'd_8', dish_90001517_bill_rate,
'd_9', dish_90003259_bill_rate,
'd_10', dish_90003886_bill_rate,
'd_11', dish_90003943_bill_rate,
'd_12', dish_90003985_bill_rate,
'd_13', dish_90004071_bill_rate,
'd_14', dish_90004578_bill_rate,
'd_15', dish_90004631_bill_rate,
'd_16', dish_90005838_bill_rate,
'd_17', dish_90005986_bill_rate,
'd_18', dish_90005993_bill_rate,
'd_19', dish_90005995_bill_rate,
'd_20', dish_90005998_bill_rate,
'd_21', dish_90006003_bill_rate,
'd_22', dish_90006006_bill_rate,
'd_23', dish_90006007_bill_rate,
'd_24', dish_90006011_bill_rate,
'd_25', dish_90006014_bill_rate,
'd_26', dish_90006016_bill_rate,
'd_27', dish_90006017_bill_rate,
'd_28', dish_90006019_bill_rate,
'd_29', dish_90006024_bill_rate,
'd_30', dish_90006025_bill_rate,
'd_31', dish_90006026_bill_rate,
'd_32', dish_90006028_bill_rate,
'd_33', dish_90006029_bill_rate,
'd_34', dish_90006030_bill_rate,
'd_35', dish_90006031_bill_rate,
'd_36', dish_90006032_bill_rate,
'd_37', dish_90006033_bill_rate,
'd_38', dish_90006034_bill_rate,
'd_39', dish_90006055_bill_rate,
'd_40', dish_90006175_bill_rate,
'd_41', dish_90006242_bill_rate,
'd_42', dish_90006319_bill_rate,
'd_43', dish_01060061_bill_rate,
'd_44', dish_01060064_bill_rate,
'd_45', dish_01060235_bill_rate,
'd_46', dish_70002027_bill_rate,
'd_47', dish_90000338_bill_rate,
'd_48', dish_90001645_bill_rate,
'd_49', dish_90001947_bill_rate,
'd_50', dish_90002360_bill_rate,
'd_51', dish_90003502_bill_rate,
'd_52', dish_90003856_bill_rate,
'd_53', dish_90003885_bill_rate,
'd_54', dish_90003956_bill_rate,
'd_55', dish_90004263_bill_rate,
'd_56', dish_90004492_bill_rate,
'd_57', dish_90004504_bill_rate,
'd_58', dish_90004569_bill_rate,
'd_59', dish_90004644_bill_rate,
'd_60', dish_90004675_bill_rate,
'd_61', dish_90005501_bill_rate,
'd_62', dish_90005526_bill_rate,
'd_63', dish_90005733_bill_rate,
'd_64', dish_90005749_bill_rate
    )
  ) AS dish_features_json
FROM 
mbr_dish_order_feature t1
LEFT JOIN (
    SELECT
        mbr_id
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
)t2 on t1.mbr_id=t2.mbr_id;

------------------------candidate------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3003, data_type='candidate')
WITH base as (
    SELECT 
        a.mbr_id
    from 
    (
        select mbr_id 
        from edw_prd.dwd_trd_pos_bill_di
        where ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 365), 'yyyymmdd')
            and store_type='大陆' and sales_mode=1 and busi_table_cou>0
        GROUP BY mbr_id
    ) a 
    LEFT ANTI JOIN 
    (
        select mbr_id
        from alg_prd.ads_alg_mbr_label_rec_pre_df
        where ds >= '${t_3}' 
        GROUP BY  mbr_id
    )b on a.mbr_id=b.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id ,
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
)

SELECT 
  t1.mbr_id,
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
      
      -- 所有 dish_xxx_bill_rate 列
'd_0', dish_03010019_bill_rate,
'd_1', dish_03010143_bill_rate,
'd_2', dish_09040049_bill_rate,
'd_3', dish_09040051_bill_rate,
'd_4', dish_09040151_bill_rate,
'd_5', dish_09040197_bill_rate,
'd_6', dish_09060100_bill_rate,
'd_7', dish_70002338_bill_rate,
'd_8', dish_90001517_bill_rate,
'd_9', dish_90003259_bill_rate,
'd_10', dish_90003886_bill_rate,
'd_11', dish_90003943_bill_rate,
'd_12', dish_90003985_bill_rate,
'd_13', dish_90004071_bill_rate,
'd_14', dish_90004578_bill_rate,
'd_15', dish_90004631_bill_rate,
'd_16', dish_90005838_bill_rate,
'd_17', dish_90005986_bill_rate,
'd_18', dish_90005993_bill_rate,
'd_19', dish_90005995_bill_rate,
'd_20', dish_90005998_bill_rate,
'd_21', dish_90006003_bill_rate,
'd_22', dish_90006006_bill_rate,
'd_23', dish_90006007_bill_rate,
'd_24', dish_90006011_bill_rate,
'd_25', dish_90006014_bill_rate,
'd_26', dish_90006016_bill_rate,
'd_27', dish_90006017_bill_rate,
'd_28', dish_90006019_bill_rate,
'd_29', dish_90006024_bill_rate,
'd_30', dish_90006025_bill_rate,
'd_31', dish_90006026_bill_rate,
'd_32', dish_90006028_bill_rate,
'd_33', dish_90006029_bill_rate,
'd_34', dish_90006030_bill_rate,
'd_35', dish_90006031_bill_rate,
'd_36', dish_90006032_bill_rate,
'd_37', dish_90006033_bill_rate,
'd_38', dish_90006034_bill_rate,
'd_39', dish_90006055_bill_rate,
'd_40', dish_90006175_bill_rate,
'd_41', dish_90006242_bill_rate,
'd_42', dish_90006319_bill_rate,
'd_43', dish_01060061_bill_rate,
'd_44', dish_01060064_bill_rate,
'd_45', dish_01060235_bill_rate,
'd_46', dish_70002027_bill_rate,
'd_47', dish_90000338_bill_rate,
'd_48', dish_90001645_bill_rate,
'd_49', dish_90001947_bill_rate,
'd_50', dish_90002360_bill_rate,
'd_51', dish_90003502_bill_rate,
'd_52', dish_90003856_bill_rate,
'd_53', dish_90003885_bill_rate,
'd_54', dish_90003956_bill_rate,
'd_55', dish_90004263_bill_rate,
'd_56', dish_90004492_bill_rate,
'd_57', dish_90004504_bill_rate,
'd_58', dish_90004569_bill_rate,
'd_59', dish_90004644_bill_rate,
'd_60', dish_90004675_bill_rate,
'd_61', dish_90005501_bill_rate,
'd_62', dish_90005526_bill_rate,
'd_63', dish_90005733_bill_rate,
'd_64', dish_90005749_bill_rate
    )
  ) AS dish_features_json
FROM 
mbr_dish_order_feature t1
LEFT JOIN (
    SELECT
        mbr_id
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
)t2 on t1.mbr_id=t2.mbr_id



-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwt_alg_mbrcls_feature_df(
-- 	mbr_id STRING,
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
-- 	 dish_features_json STRING) 
-- PARTITIONED BY (ds STRING, mbr_label STRING, data_type STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true') 
-- LIFECYCLE 3;