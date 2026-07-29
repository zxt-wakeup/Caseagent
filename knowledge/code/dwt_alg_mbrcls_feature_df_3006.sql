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
----------------------------------------------- 3006 -----------------------------------------------
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3006, data_type='seed')
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3006'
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
'd_0', dish_14090044_bill_rate,
'd_1', dish_70000553_bill_rate,
'd_2', dish_90001053_bill_rate,
'd_3', dish_90001201_bill_rate,
'd_4', dish_90001280_bill_rate,
'd_5', dish_90002016_bill_rate,
'd_6', dish_90002132_bill_rate,
'd_7', dish_90002134_bill_rate,
'd_8', dish_90002135_bill_rate,
'd_9', dish_90002161_bill_rate,
'd_10', dish_90002171_bill_rate,
'd_11', dish_90002936_bill_rate,
'd_12', dish_90003213_bill_rate,
'd_13', dish_90003262_bill_rate,
'd_14', dish_90003454_bill_rate,
'd_15', dish_90003548_bill_rate,
'd_16', dish_90003682_bill_rate,
'd_17', dish_90003719_bill_rate,
'd_18', dish_90003781_bill_rate,
'd_19', dish_90003806_bill_rate,
'd_20', dish_90003808_bill_rate,
'd_21', dish_90003848_bill_rate,
'd_22', dish_90003898_bill_rate,
'd_23', dish_90004048_bill_rate,
'd_24', dish_90004094_bill_rate,
'd_25', dish_90004196_bill_rate,
'd_26', dish_90004197_bill_rate,
'd_27', dish_90004198_bill_rate,
'd_28', dish_90004201_bill_rate,
'd_29', dish_90004329_bill_rate,
'd_30', dish_90004489_bill_rate,
'd_31', dish_90004491_bill_rate,
'd_32', dish_90004544_bill_rate,
'd_33', dish_90004771_bill_rate,
'd_34', dish_90004826_bill_rate,
'd_35', dish_90004859_bill_rate,
'd_36', dish_90004867_bill_rate,
'd_37', dish_90004868_bill_rate,
'd_38', dish_90004879_bill_rate,
'd_39', dish_90004903_bill_rate,
'd_40', dish_90004959_bill_rate,
'd_41', dish_90004961_bill_rate,
'd_42', dish_90004980_bill_rate,
'd_43', dish_90005087_bill_rate,
'd_44', dish_90005097_bill_rate,
'd_45', dish_90005190_bill_rate,
'd_46', dish_90005191_bill_rate,
'd_47', dish_90005259_bill_rate,
'd_48', dish_90005304_bill_rate,
'd_49', dish_90005305_bill_rate,
'd_50', dish_90005307_bill_rate,
'd_51', dish_90005315_bill_rate,
'd_52', dish_90005316_bill_rate,
'd_53', dish_90005317_bill_rate,
'd_54', dish_90005322_bill_rate,
'd_55', dish_90005405_bill_rate,
'd_56', dish_90005447_bill_rate,
'd_57', dish_90005479_bill_rate,
'd_58', dish_90005630_bill_rate,
'd_59', dish_90005680_bill_rate,
'd_60', dish_90005688_bill_rate,
'd_61', dish_90005709_bill_rate,
'd_62', dish_90005736_bill_rate,
'd_63', dish_90005800_bill_rate,
'd_64', dish_90005816_bill_rate,
'd_65', dish_90005818_bill_rate,
'd_66', dish_90005825_bill_rate,
'd_67', dish_90005851_bill_rate,
'd_68', dish_90006163_bill_rate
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
INSERT OVERWRITE alg_prd.dwt_alg_mbrcls_feature_df PARTITION(ds='${bizdate}', mbr_label=3006, data_type='candidate')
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
'd_0', dish_14090044_bill_rate,
'd_1', dish_70000553_bill_rate,
'd_2', dish_90001053_bill_rate,
'd_3', dish_90001201_bill_rate,
'd_4', dish_90001280_bill_rate,
'd_5', dish_90002016_bill_rate,
'd_6', dish_90002132_bill_rate,
'd_7', dish_90002134_bill_rate,
'd_8', dish_90002135_bill_rate,
'd_9', dish_90002161_bill_rate,
'd_10', dish_90002171_bill_rate,
'd_11', dish_90002936_bill_rate,
'd_12', dish_90003213_bill_rate,
'd_13', dish_90003262_bill_rate,
'd_14', dish_90003454_bill_rate,
'd_15', dish_90003548_bill_rate,
'd_16', dish_90003682_bill_rate,
'd_17', dish_90003719_bill_rate,
'd_18', dish_90003781_bill_rate,
'd_19', dish_90003806_bill_rate,
'd_20', dish_90003808_bill_rate,
'd_21', dish_90003848_bill_rate,
'd_22', dish_90003898_bill_rate,
'd_23', dish_90004048_bill_rate,
'd_24', dish_90004094_bill_rate,
'd_25', dish_90004196_bill_rate,
'd_26', dish_90004197_bill_rate,
'd_27', dish_90004198_bill_rate,
'd_28', dish_90004201_bill_rate,
'd_29', dish_90004329_bill_rate,
'd_30', dish_90004489_bill_rate,
'd_31', dish_90004491_bill_rate,
'd_32', dish_90004544_bill_rate,
'd_33', dish_90004771_bill_rate,
'd_34', dish_90004826_bill_rate,
'd_35', dish_90004859_bill_rate,
'd_36', dish_90004867_bill_rate,
'd_37', dish_90004868_bill_rate,
'd_38', dish_90004879_bill_rate,
'd_39', dish_90004903_bill_rate,
'd_40', dish_90004959_bill_rate,
'd_41', dish_90004961_bill_rate,
'd_42', dish_90004980_bill_rate,
'd_43', dish_90005087_bill_rate,
'd_44', dish_90005097_bill_rate,
'd_45', dish_90005190_bill_rate,
'd_46', dish_90005191_bill_rate,
'd_47', dish_90005259_bill_rate,
'd_48', dish_90005304_bill_rate,
'd_49', dish_90005305_bill_rate,
'd_50', dish_90005307_bill_rate,
'd_51', dish_90005315_bill_rate,
'd_52', dish_90005316_bill_rate,
'd_53', dish_90005317_bill_rate,
'd_54', dish_90005322_bill_rate,
'd_55', dish_90005405_bill_rate,
'd_56', dish_90005447_bill_rate,
'd_57', dish_90005479_bill_rate,
'd_58', dish_90005630_bill_rate,
'd_59', dish_90005680_bill_rate,
'd_60', dish_90005688_bill_rate,
'd_61', dish_90005709_bill_rate,
'd_62', dish_90005736_bill_rate,
'd_63', dish_90005800_bill_rate,
'd_64', dish_90005816_bill_rate,
'd_65', dish_90005818_bill_rate,
'd_66', dish_90005825_bill_rate,
'd_67', dish_90005851_bill_rate,
'd_68', dish_90006163_bill_rate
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