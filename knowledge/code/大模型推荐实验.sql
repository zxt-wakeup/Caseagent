--odps sql 
--********************************************************************--
--创建时间:2025-12-09 10:31:32
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select dish_code,dish_name_pad,dish_category_code
from alg_prd.src_feishu_taste_dish_df
where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
group by dish_code,dish_name_pad,dish_category_code
UNION 
SELECT dish_code,dish_name_pad,dish_category_code
FROM udi.src_feishu_dish_category_df
WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') and dish_category_code != '3003'
GROUP BY dish_code,dish_name_pad,dish_category_code


SELECT *
FROM alg_prd.dwd_alg_dish_recommend_event_show_di a 
LEFT JOIN (
    SELECT mbr_id
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_level_code'),'0') mbr_level_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.belong_store_code'),'0') belong_store_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.mbr_sex_code'),'0') mbr_sex_code
            ,nvl(GET_JSON_OBJECT(mbr_feature,'$.personal_needs'),0) personal_needs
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
)b on a.mbr_id = b.mbr_id
LEFT JOIN (
    SELECT store_code,province_name,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') 
)c on b.belong_store_code = c.store_code
WHERE ds = '20251206' and label_id!='' 
