--odps sql 
--********************************************************************--
--创建时间:2025-07-30 11:10:23
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table fy003_mbrrec_feature_trianmbr_3003_1
CREATE TABLE fy003_mbrrec_feature_trianmbr_3003_1 LIFECYCLE 10 AS
select 
    t1.*,if(t2.mbr_id is NOT NULL,1,0) as is_click
from (
    SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,ts   
    FROM alg_prd.dwd_alg_dish_recommend_event_show_di
    WHERE ds >= '20250615' and label_id='3003' 
        and nvl(bill_no,'')!='' and nvl(pos_store_id,'')!='' and nvl(dish_code,'')!='' and nvl(mbr_id,'')!=''
    GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,ts 
)t1
left join (
    SELECT pos_store_id,bill_no,dish_code,mbr_id
    FROM edw_prd.dwd_trd_order_di
    WHERE ds >= '20250615'
    GROUP BY pos_store_id,bill_no,dish_code,mbr_id
)t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
left JOIN (
    
)

DROP table fy003_mbrrec_feature_trianmbr_3003_1

select is_click,count(1) from fy003_mbrrec_feature_trianmbr_3003_1
GROUP BY is_click


select * from fy003_mbrrec_feature_trianmbr_3003_1



select *
from (
    SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,ts   
    FROM alg_prd.dwd_alg_dish_recommend_event_show_di
    WHERE ds >= '20250615' and label_id='3003'
)
where rn=1
)t1 
LEFT JOIN 
(
SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
FROM alg_prd.dwd_alg_dish_recommend_event_click_di
WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3003'
GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name

)t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
and t1.label_id=t2.label_id and t1.label_name=t2.label_name











SELECT * from ads_alg_dish_recommend_df

SELECT count(1)
FROM fy002_mbrcls_feature_trianmbr_3003_2

DROP TABLE fy002_mbrcls_feature_trianmbr_3003_2

CREATE TABLE fy002_mbrcls_feature_trianmbr_3003_2 LIFECYCLE 100 AS
SELECT 
    a.*
FROM fy002_mbrcls_feature_trianmbr_3003_1 a 
INNER JOIN 
(
    SELECT 
        t1.mbr_id
    FROM 
    (
        select *
        from (
            SELECT *
                ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds >= '20250615'  and label_id='3003'
        )
        where rn=1
    )t1 
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3003'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name

    )t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
        and t1.label_id=t2.label_id and t1.label_name=t2.label_name
    GROUP BY t1.mbr_id
)b ON a.mbr_id=b.mbr_id;


CREATE TABLE fy002_mbrcls_feature_trianmbr_3003_1 LIFECYCLE 100 AS
WITH base as (
    SELECT 
        t1.mbr_id
    FROM 
    (
        select *
        from (
            SELECT *
                ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds >= '20250615'  and label_id='3003'
        )
        where rn=1
    )t1 
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >= '20250615' and add_result='加' and is_success='成功'  and label_id='3003'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name

    )t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
        and t1.label_id=t2.label_id and t1.label_name=t2.label_name
    GROUP BY t1.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id,
        MAX(ds) last_bill_dt,
        MIN(ds) first_bill_dt,
        count(distinct dish_code) dish_cnt,
        count(distinct pos_id) bill_cnt,
        count(distinct if(schedule_name='午市',pos_id,null)) mbr_schedule_name_1_cnt,
        count(distinct if(schedule_name='晚市',pos_id,null)) mbr_schedule_name_2_cnt,
        count(distinct if(schedule_name='夜市',pos_id,null)) mbr_schedule_name_3_cnt,
        
        count(distinct if(dish_code='90006055',pos_id,null)) dish_90006055_bill_cnt,
        count(distinct if(dish_code='90001645',pos_id,null)) dish_90001645_bill_cnt,
        count(distinct if(dish_code='90003886',pos_id,null)) dish_90003886_bill_cnt,
        count(distinct if(dish_code='90003856',pos_id,null)) dish_90003856_bill_cnt,
        count(distinct if(dish_code='90000338',pos_id,null)) dish_90000338_bill_cnt,
        count(distinct if(dish_code='90004504',pos_id,null)) dish_90004504_bill_cnt,
        count(distinct if(dish_code='70002338',pos_id,null)) dish_70002338_bill_cnt,
        count(distinct if(dish_code='90006319',pos_id,null)) dish_90006319_bill_cnt,
        count(distinct if(dish_code='90004675',pos_id,null)) dish_90004675_bill_cnt,
        count(distinct if(dish_code='90006024',pos_id,null)) dish_90006024_bill_cnt,
        count(distinct if(dish_code='90006011',pos_id,null)) dish_90006011_bill_cnt,
        count(distinct if(dish_code='90006017',pos_id,null)) dish_90006017_bill_cnt,
        count(distinct if(dish_code='90006030',pos_id,null)) dish_90006030_bill_cnt,
        count(distinct if(dish_code='90004492',pos_id,null)) dish_90004492_bill_cnt,
        count(distinct if(dish_code='90006028',pos_id,null)) dish_90006028_bill_cnt,
        count(distinct if(dish_code='90006032',pos_id,null)) dish_90006032_bill_cnt,
        count(distinct if(dish_code='90005733',pos_id,null)) dish_90005733_bill_cnt,
        count(distinct if(dish_code='90006031',pos_id,null)) dish_90006031_bill_cnt,
        count(distinct if(dish_code='09060100',pos_id,null)) dish_09060100_bill_cnt,
        count(distinct if(dish_code='90003885',pos_id,null)) dish_90003885_bill_cnt,
        count(distinct if(dish_code='90003259',pos_id,null)) dish_90003259_bill_cnt,
        count(distinct if(dish_code='90004631',pos_id,null)) dish_90004631_bill_cnt,
        count(distinct if(dish_code='90005501',pos_id,null)) dish_90005501_bill_cnt,
        count(distinct if(dish_code='90003943',pos_id,null)) dish_90003943_bill_cnt,
        count(distinct if(dish_code='90001947',pos_id,null)) dish_90001947_bill_cnt,
        count(distinct if(dish_code='90005993',pos_id,null)) dish_90005993_bill_cnt,
        count(distinct if(dish_code='09040049',pos_id,null)) dish_09040049_bill_cnt,
        count(distinct if(dish_code='01060235',pos_id,null)) dish_01060235_bill_cnt,
        count(distinct if(dish_code='09040151',pos_id,null)) dish_09040151_bill_cnt,
        count(distinct if(dish_code='90005995',pos_id,null)) dish_90005995_bill_cnt,
        count(distinct if(dish_code='90006003',pos_id,null)) dish_90006003_bill_cnt,
        count(distinct if(dish_code='90004578',pos_id,null)) dish_90004578_bill_cnt,
        count(distinct if(dish_code='90006016',pos_id,null)) dish_90006016_bill_cnt,
        count(distinct if(dish_code='90005838',pos_id,null)) dish_90005838_bill_cnt,
        count(distinct if(dish_code='09040051',pos_id,null)) dish_09040051_bill_cnt,
        count(distinct if(dish_code='90002360',pos_id,null)) dish_90002360_bill_cnt,
        count(distinct if(dish_code='70002027',pos_id,null)) dish_70002027_bill_cnt,
        count(distinct if(dish_code='90006026',pos_id,null)) dish_90006026_bill_cnt,
        count(distinct if(dish_code='01060061',pos_id,null)) dish_01060061_bill_cnt,
        count(distinct if(dish_code='90003985',pos_id,null)) dish_90003985_bill_cnt,
        count(distinct if(dish_code='90006007',pos_id,null)) dish_90006007_bill_cnt,
        count(distinct if(dish_code='90006242',pos_id,null)) dish_90006242_bill_cnt,
        count(distinct if(dish_code='09040197',pos_id,null)) dish_09040197_bill_cnt,
        count(distinct if(dish_code='90006019',pos_id,null)) dish_90006019_bill_cnt,
        count(distinct if(dish_code='90003956',pos_id,null)) dish_90003956_bill_cnt,
        count(distinct if(dish_code='90005749',pos_id,null)) dish_90005749_bill_cnt,
        count(distinct if(dish_code='90004569',pos_id,null)) dish_90004569_bill_cnt,
        count(distinct if(dish_code='90006006',pos_id,null)) dish_90006006_bill_cnt,
        count(distinct if(dish_code='90006175',pos_id,null)) dish_90006175_bill_cnt,
        count(distinct if(dish_code='90004644',pos_id,null)) dish_90004644_bill_cnt,
        count(distinct if(dish_code='90005526',pos_id,null)) dish_90005526_bill_cnt,
        count(distinct if(dish_code='90004071',pos_id,null)) dish_90004071_bill_cnt,
        count(distinct if(dish_code='90006034',pos_id,null)) dish_90006034_bill_cnt,
        count(distinct if(dish_code='90005986',pos_id,null)) dish_90005986_bill_cnt,
        count(distinct if(dish_code='90006014',pos_id,null)) dish_90006014_bill_cnt,
        count(distinct if(dish_code='90006029',pos_id,null)) dish_90006029_bill_cnt,
        count(distinct if(dish_code='90001517',pos_id,null)) dish_90001517_bill_cnt,
        count(distinct if(dish_code='03010143',pos_id,null)) dish_03010143_bill_cnt,
        count(distinct if(dish_code='90006025',pos_id,null)) dish_90006025_bill_cnt,
        count(distinct if(dish_code='90004263',pos_id,null)) dish_90004263_bill_cnt,
        count(distinct if(dish_code='01060064',pos_id,null)) dish_01060064_bill_cnt,
        count(distinct if(dish_code='90006033',pos_id,null)) dish_90006033_bill_cnt,
        count(distinct if(dish_code='03010019',pos_id,null)) dish_03010019_bill_cnt,
        count(distinct if(dish_code='90005998',pos_id,null)) dish_90005998_bill_cnt,
        count(distinct if(dish_code='90003502',pos_id,null)) dish_90003502_bill_cnt,

        round(count(distinct if(dish_code='90006055',pos_id,null))/count(distinct pos_id),4) dish_90006055_bill_rate,
        round(count(distinct if(dish_code='90001645',pos_id,null))/count(distinct pos_id),4) dish_90001645_bill_rate,
        round(count(distinct if(dish_code='90003886',pos_id,null))/count(distinct pos_id),4) dish_90003886_bill_rate,
        round(count(distinct if(dish_code='90003856',pos_id,null))/count(distinct pos_id),4) dish_90003856_bill_rate,
        round(count(distinct if(dish_code='90000338',pos_id,null))/count(distinct pos_id),4) dish_90000338_bill_rate,
        round(count(distinct if(dish_code='90004504',pos_id,null))/count(distinct pos_id),4) dish_90004504_bill_rate,
        round(count(distinct if(dish_code='70002338',pos_id,null))/count(distinct pos_id),4) dish_70002338_bill_rate,
        round(count(distinct if(dish_code='90006319',pos_id,null))/count(distinct pos_id),4) dish_90006319_bill_rate,
        round(count(distinct if(dish_code='90004675',pos_id,null))/count(distinct pos_id),4) dish_90004675_bill_rate,
        round(count(distinct if(dish_code='90006024',pos_id,null))/count(distinct pos_id),4) dish_90006024_bill_rate,
        round(count(distinct if(dish_code='90006011',pos_id,null))/count(distinct pos_id),4) dish_90006011_bill_rate,
        round(count(distinct if(dish_code='90006017',pos_id,null))/count(distinct pos_id),4) dish_90006017_bill_rate,
        round(count(distinct if(dish_code='90006030',pos_id,null))/count(distinct pos_id),4) dish_90006030_bill_rate,
        round(count(distinct if(dish_code='90004492',pos_id,null))/count(distinct pos_id),4) dish_90004492_bill_rate,
        round(count(distinct if(dish_code='90006028',pos_id,null))/count(distinct pos_id),4) dish_90006028_bill_rate,
        round(count(distinct if(dish_code='90006032',pos_id,null))/count(distinct pos_id),4) dish_90006032_bill_rate,
        round(count(distinct if(dish_code='90005733',pos_id,null))/count(distinct pos_id),4) dish_90005733_bill_rate,
        round(count(distinct if(dish_code='90006031',pos_id,null))/count(distinct pos_id),4) dish_90006031_bill_rate,
        round(count(distinct if(dish_code='09060100',pos_id,null))/count(distinct pos_id),4) dish_09060100_bill_rate,
        round(count(distinct if(dish_code='90003885',pos_id,null))/count(distinct pos_id),4) dish_90003885_bill_rate,
        round(count(distinct if(dish_code='90003259',pos_id,null))/count(distinct pos_id),4) dish_90003259_bill_rate,
        round(count(distinct if(dish_code='90004631',pos_id,null))/count(distinct pos_id),4) dish_90004631_bill_rate,
        round(count(distinct if(dish_code='90005501',pos_id,null))/count(distinct pos_id),4) dish_90005501_bill_rate,
        round(count(distinct if(dish_code='90003943',pos_id,null))/count(distinct pos_id),4) dish_90003943_bill_rate,
        round(count(distinct if(dish_code='90001947',pos_id,null))/count(distinct pos_id),4) dish_90001947_bill_rate,
        round(count(distinct if(dish_code='90005993',pos_id,null))/count(distinct pos_id),4) dish_90005993_bill_rate,
        round(count(distinct if(dish_code='09040049',pos_id,null))/count(distinct pos_id),4) dish_09040049_bill_rate,
        round(count(distinct if(dish_code='01060235',pos_id,null))/count(distinct pos_id),4) dish_01060235_bill_rate,
        round(count(distinct if(dish_code='09040151',pos_id,null))/count(distinct pos_id),4) dish_09040151_bill_rate,
        round(count(distinct if(dish_code='90005995',pos_id,null))/count(distinct pos_id),4) dish_90005995_bill_rate,
        round(count(distinct if(dish_code='90006003',pos_id,null))/count(distinct pos_id),4) dish_90006003_bill_rate,
        round(count(distinct if(dish_code='90004578',pos_id,null))/count(distinct pos_id),4) dish_90004578_bill_rate,
        round(count(distinct if(dish_code='90006016',pos_id,null))/count(distinct pos_id),4) dish_90006016_bill_rate,
        round(count(distinct if(dish_code='90005838',pos_id,null))/count(distinct pos_id),4) dish_90005838_bill_rate,
        round(count(distinct if(dish_code='09040051',pos_id,null))/count(distinct pos_id),4) dish_09040051_bill_rate,
        round(count(distinct if(dish_code='90002360',pos_id,null))/count(distinct pos_id),4) dish_90002360_bill_rate,
        round(count(distinct if(dish_code='70002027',pos_id,null))/count(distinct pos_id),4) dish_70002027_bill_rate,
        round(count(distinct if(dish_code='90006026',pos_id,null))/count(distinct pos_id),4) dish_90006026_bill_rate,
        round(count(distinct if(dish_code='01060061',pos_id,null))/count(distinct pos_id),4) dish_01060061_bill_rate,
        round(count(distinct if(dish_code='90003985',pos_id,null))/count(distinct pos_id),4) dish_90003985_bill_rate,
        round(count(distinct if(dish_code='90006007',pos_id,null))/count(distinct pos_id),4) dish_90006007_bill_rate,
        round(count(distinct if(dish_code='90006242',pos_id,null))/count(distinct pos_id),4) dish_90006242_bill_rate,
        round(count(distinct if(dish_code='09040197',pos_id,null))/count(distinct pos_id),4) dish_09040197_bill_rate,
        round(count(distinct if(dish_code='90006019',pos_id,null))/count(distinct pos_id),4) dish_90006019_bill_rate,
        round(count(distinct if(dish_code='90003956',pos_id,null))/count(distinct pos_id),4) dish_90003956_bill_rate,
        round(count(distinct if(dish_code='90005749',pos_id,null))/count(distinct pos_id),4) dish_90005749_bill_rate,
        round(count(distinct if(dish_code='90004569',pos_id,null))/count(distinct pos_id),4) dish_90004569_bill_rate,
        round(count(distinct if(dish_code='90006006',pos_id,null))/count(distinct pos_id),4) dish_90006006_bill_rate,
        round(count(distinct if(dish_code='90006175',pos_id,null))/count(distinct pos_id),4) dish_90006175_bill_rate,
        round(count(distinct if(dish_code='90004644',pos_id,null))/count(distinct pos_id),4) dish_90004644_bill_rate,
        round(count(distinct if(dish_code='90005526',pos_id,null))/count(distinct pos_id),4) dish_90005526_bill_rate,
        round(count(distinct if(dish_code='90004071',pos_id,null))/count(distinct pos_id),4) dish_90004071_bill_rate,
        round(count(distinct if(dish_code='90006034',pos_id,null))/count(distinct pos_id),4) dish_90006034_bill_rate,
        round(count(distinct if(dish_code='90005986',pos_id,null))/count(distinct pos_id),4) dish_90005986_bill_rate,
        round(count(distinct if(dish_code='90006014',pos_id,null))/count(distinct pos_id),4) dish_90006014_bill_rate,
        round(count(distinct if(dish_code='90006029',pos_id,null))/count(distinct pos_id),4) dish_90006029_bill_rate,
        round(count(distinct if(dish_code='90001517',pos_id,null))/count(distinct pos_id),4) dish_90001517_bill_rate,
        round(count(distinct if(dish_code='03010143',pos_id,null))/count(distinct pos_id),4) dish_03010143_bill_rate,
        round(count(distinct if(dish_code='90006025',pos_id,null))/count(distinct pos_id),4) dish_90006025_bill_rate,
        round(count(distinct if(dish_code='90004263',pos_id,null))/count(distinct pos_id),4) dish_90004263_bill_rate,
        round(count(distinct if(dish_code='01060064',pos_id,null))/count(distinct pos_id),4) dish_01060064_bill_rate,
        round(count(distinct if(dish_code='90006033',pos_id,null))/count(distinct pos_id),4) dish_90006033_bill_rate,
        round(count(distinct if(dish_code='03010019',pos_id,null))/count(distinct pos_id),4) dish_03010019_bill_rate,
        round(count(distinct if(dish_code='90005998',pos_id,null))/count(distinct pos_id),4) dish_90005998_bill_rate,
        round(count(distinct if(dish_code='90003502',pos_id,null))/count(distinct pos_id),4) dish_90003502_bill_rate
    FROM  
    base a 
    INNER JOIN 
    edw_prd.dwd_trd_order_di b ON a.mbr_id=b.mbr_id
    WHERE b.ds>=20230101
    GROUP BY b.mbr_id
)

SELECT 
    t1.*
    ,t2.mbr_level_code
    ,t2.belong_store_code
    ,t2.area_city_id
    ,t2.pro_id
    ,t2.age_stage
    ,t2.mbr_sex_code
    ,store_last_30_day_bill_count,store_last_30_day_bill_money,store_last_30_day_bill_money_avg
    ,store_last_90_day_bill_count,store_last_90_day_bill_money,store_last_90_day_bill_money_avg
    ,store_last_365_day_bill_count,store_last_365_day_bill_money,store_last_365_day_bill_money_avg
    ,overall_sleeping_days
    ,last_365_day_team_building_bill_count
    ,last_365_day_children_bill_count
    ,last_365_bill_avg_interval_days
    ,is_stu
    ,person_cou_avg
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




SELECT count(1) from fy002_mbrcls_feature_trianmbr_3003_1;

desc fy002_mbrcls_feature_trianmbr_3003_1

DROP TABLE  fy002_mbrcls_feature_targetmbr_3003_1






CREATE TABLE fy002_mbrcls_feature_targetmbr_3003_1 LIFECYCLE 100 AS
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
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = MAX_PT('volce_cdp.ads_cdp_mbr_order_dish_preference_df')
        and is_pref_flag = 1 
        GROUP BY  mbr_id
    )b on a.mbr_id=b.mbr_id
)
,mbr_dish_order_feature as (
    SELECT b.mbr_id,
        MAX(ds) last_bill_dt,
        MIN(ds) first_bill_dt,
        count(distinct dish_code) dish_cnt,
        count(distinct pos_id) bill_cnt,
        count(distinct if(schedule_name='午市',pos_id,null)) mbr_schedule_name_1_cnt,
        count(distinct if(schedule_name='晚市',pos_id,null)) mbr_schedule_name_2_cnt,
        count(distinct if(schedule_name='夜市',pos_id,null)) mbr_schedule_name_3_cnt,
        
        count(distinct if(dish_code='90006055',pos_id,null)) dish_90006055_bill_cnt,
        count(distinct if(dish_code='90001645',pos_id,null)) dish_90001645_bill_cnt,
        count(distinct if(dish_code='90003886',pos_id,null)) dish_90003886_bill_cnt,
        count(distinct if(dish_code='90003856',pos_id,null)) dish_90003856_bill_cnt,
        count(distinct if(dish_code='90000338',pos_id,null)) dish_90000338_bill_cnt,
        count(distinct if(dish_code='90004504',pos_id,null)) dish_90004504_bill_cnt,
        count(distinct if(dish_code='70002338',pos_id,null)) dish_70002338_bill_cnt,
        count(distinct if(dish_code='90006319',pos_id,null)) dish_90006319_bill_cnt,
        count(distinct if(dish_code='90004675',pos_id,null)) dish_90004675_bill_cnt,
        count(distinct if(dish_code='90006024',pos_id,null)) dish_90006024_bill_cnt,
        count(distinct if(dish_code='90006011',pos_id,null)) dish_90006011_bill_cnt,
        count(distinct if(dish_code='90006017',pos_id,null)) dish_90006017_bill_cnt,
        count(distinct if(dish_code='90006030',pos_id,null)) dish_90006030_bill_cnt,
        count(distinct if(dish_code='90004492',pos_id,null)) dish_90004492_bill_cnt,
        count(distinct if(dish_code='90006028',pos_id,null)) dish_90006028_bill_cnt,
        count(distinct if(dish_code='90006032',pos_id,null)) dish_90006032_bill_cnt,
        count(distinct if(dish_code='90005733',pos_id,null)) dish_90005733_bill_cnt,
        count(distinct if(dish_code='90006031',pos_id,null)) dish_90006031_bill_cnt,
        count(distinct if(dish_code='09060100',pos_id,null)) dish_09060100_bill_cnt,
        count(distinct if(dish_code='90003885',pos_id,null)) dish_90003885_bill_cnt,
        count(distinct if(dish_code='90003259',pos_id,null)) dish_90003259_bill_cnt,
        count(distinct if(dish_code='90004631',pos_id,null)) dish_90004631_bill_cnt,
        count(distinct if(dish_code='90005501',pos_id,null)) dish_90005501_bill_cnt,
        count(distinct if(dish_code='90003943',pos_id,null)) dish_90003943_bill_cnt,
        count(distinct if(dish_code='90001947',pos_id,null)) dish_90001947_bill_cnt,
        count(distinct if(dish_code='90005993',pos_id,null)) dish_90005993_bill_cnt,
        count(distinct if(dish_code='09040049',pos_id,null)) dish_09040049_bill_cnt,
        count(distinct if(dish_code='01060235',pos_id,null)) dish_01060235_bill_cnt,
        count(distinct if(dish_code='09040151',pos_id,null)) dish_09040151_bill_cnt,
        count(distinct if(dish_code='90005995',pos_id,null)) dish_90005995_bill_cnt,
        count(distinct if(dish_code='90006003',pos_id,null)) dish_90006003_bill_cnt,
        count(distinct if(dish_code='90004578',pos_id,null)) dish_90004578_bill_cnt,
        count(distinct if(dish_code='90006016',pos_id,null)) dish_90006016_bill_cnt,
        count(distinct if(dish_code='90005838',pos_id,null)) dish_90005838_bill_cnt,
        count(distinct if(dish_code='09040051',pos_id,null)) dish_09040051_bill_cnt,
        count(distinct if(dish_code='90002360',pos_id,null)) dish_90002360_bill_cnt,
        count(distinct if(dish_code='70002027',pos_id,null)) dish_70002027_bill_cnt,
        count(distinct if(dish_code='90006026',pos_id,null)) dish_90006026_bill_cnt,
        count(distinct if(dish_code='01060061',pos_id,null)) dish_01060061_bill_cnt,
        count(distinct if(dish_code='90003985',pos_id,null)) dish_90003985_bill_cnt,
        count(distinct if(dish_code='90006007',pos_id,null)) dish_90006007_bill_cnt,
        count(distinct if(dish_code='90006242',pos_id,null)) dish_90006242_bill_cnt,
        count(distinct if(dish_code='09040197',pos_id,null)) dish_09040197_bill_cnt,
        count(distinct if(dish_code='90006019',pos_id,null)) dish_90006019_bill_cnt,
        count(distinct if(dish_code='90003956',pos_id,null)) dish_90003956_bill_cnt,
        count(distinct if(dish_code='90005749',pos_id,null)) dish_90005749_bill_cnt,
        count(distinct if(dish_code='90004569',pos_id,null)) dish_90004569_bill_cnt,
        count(distinct if(dish_code='90006006',pos_id,null)) dish_90006006_bill_cnt,
        count(distinct if(dish_code='90006175',pos_id,null)) dish_90006175_bill_cnt,
        count(distinct if(dish_code='90004644',pos_id,null)) dish_90004644_bill_cnt,
        count(distinct if(dish_code='90005526',pos_id,null)) dish_90005526_bill_cnt,
        count(distinct if(dish_code='90004071',pos_id,null)) dish_90004071_bill_cnt,
        count(distinct if(dish_code='90006034',pos_id,null)) dish_90006034_bill_cnt,
        count(distinct if(dish_code='90005986',pos_id,null)) dish_90005986_bill_cnt,
        count(distinct if(dish_code='90006014',pos_id,null)) dish_90006014_bill_cnt,
        count(distinct if(dish_code='90006029',pos_id,null)) dish_90006029_bill_cnt,
        count(distinct if(dish_code='90001517',pos_id,null)) dish_90001517_bill_cnt,
        count(distinct if(dish_code='03010143',pos_id,null)) dish_03010143_bill_cnt,
        count(distinct if(dish_code='90006025',pos_id,null)) dish_90006025_bill_cnt,
        count(distinct if(dish_code='90004263',pos_id,null)) dish_90004263_bill_cnt,
        count(distinct if(dish_code='01060064',pos_id,null)) dish_01060064_bill_cnt,
        count(distinct if(dish_code='90006033',pos_id,null)) dish_90006033_bill_cnt,
        count(distinct if(dish_code='03010019',pos_id,null)) dish_03010019_bill_cnt,
        count(distinct if(dish_code='90005998',pos_id,null)) dish_90005998_bill_cnt,
        count(distinct if(dish_code='90003502',pos_id,null)) dish_90003502_bill_cnt,

        round(count(distinct if(dish_code='90006055',pos_id,null))/count(distinct pos_id),4) dish_90006055_bill_rate,
        round(count(distinct if(dish_code='90001645',pos_id,null))/count(distinct pos_id),4) dish_90001645_bill_rate,
        round(count(distinct if(dish_code='90003886',pos_id,null))/count(distinct pos_id),4) dish_90003886_bill_rate,
        round(count(distinct if(dish_code='90003856',pos_id,null))/count(distinct pos_id),4) dish_90003856_bill_rate,
        round(count(distinct if(dish_code='90000338',pos_id,null))/count(distinct pos_id),4) dish_90000338_bill_rate,
        round(count(distinct if(dish_code='90004504',pos_id,null))/count(distinct pos_id),4) dish_90004504_bill_rate,
        round(count(distinct if(dish_code='70002338',pos_id,null))/count(distinct pos_id),4) dish_70002338_bill_rate,
        round(count(distinct if(dish_code='90006319',pos_id,null))/count(distinct pos_id),4) dish_90006319_bill_rate,
        round(count(distinct if(dish_code='90004675',pos_id,null))/count(distinct pos_id),4) dish_90004675_bill_rate,
        round(count(distinct if(dish_code='90006024',pos_id,null))/count(distinct pos_id),4) dish_90006024_bill_rate,
        round(count(distinct if(dish_code='90006011',pos_id,null))/count(distinct pos_id),4) dish_90006011_bill_rate,
        round(count(distinct if(dish_code='90006017',pos_id,null))/count(distinct pos_id),4) dish_90006017_bill_rate,
        round(count(distinct if(dish_code='90006030',pos_id,null))/count(distinct pos_id),4) dish_90006030_bill_rate,
        round(count(distinct if(dish_code='90004492',pos_id,null))/count(distinct pos_id),4) dish_90004492_bill_rate,
        round(count(distinct if(dish_code='90006028',pos_id,null))/count(distinct pos_id),4) dish_90006028_bill_rate,
        round(count(distinct if(dish_code='90006032',pos_id,null))/count(distinct pos_id),4) dish_90006032_bill_rate,
        round(count(distinct if(dish_code='90005733',pos_id,null))/count(distinct pos_id),4) dish_90005733_bill_rate,
        round(count(distinct if(dish_code='90006031',pos_id,null))/count(distinct pos_id),4) dish_90006031_bill_rate,
        round(count(distinct if(dish_code='09060100',pos_id,null))/count(distinct pos_id),4) dish_09060100_bill_rate,
        round(count(distinct if(dish_code='90003885',pos_id,null))/count(distinct pos_id),4) dish_90003885_bill_rate,
        round(count(distinct if(dish_code='90003259',pos_id,null))/count(distinct pos_id),4) dish_90003259_bill_rate,
        round(count(distinct if(dish_code='90004631',pos_id,null))/count(distinct pos_id),4) dish_90004631_bill_rate,
        round(count(distinct if(dish_code='90005501',pos_id,null))/count(distinct pos_id),4) dish_90005501_bill_rate,
        round(count(distinct if(dish_code='90003943',pos_id,null))/count(distinct pos_id),4) dish_90003943_bill_rate,
        round(count(distinct if(dish_code='90001947',pos_id,null))/count(distinct pos_id),4) dish_90001947_bill_rate,
        round(count(distinct if(dish_code='90005993',pos_id,null))/count(distinct pos_id),4) dish_90005993_bill_rate,
        round(count(distinct if(dish_code='09040049',pos_id,null))/count(distinct pos_id),4) dish_09040049_bill_rate,
        round(count(distinct if(dish_code='01060235',pos_id,null))/count(distinct pos_id),4) dish_01060235_bill_rate,
        round(count(distinct if(dish_code='09040151',pos_id,null))/count(distinct pos_id),4) dish_09040151_bill_rate,
        round(count(distinct if(dish_code='90005995',pos_id,null))/count(distinct pos_id),4) dish_90005995_bill_rate,
        round(count(distinct if(dish_code='90006003',pos_id,null))/count(distinct pos_id),4) dish_90006003_bill_rate,
        round(count(distinct if(dish_code='90004578',pos_id,null))/count(distinct pos_id),4) dish_90004578_bill_rate,
        round(count(distinct if(dish_code='90006016',pos_id,null))/count(distinct pos_id),4) dish_90006016_bill_rate,
        round(count(distinct if(dish_code='90005838',pos_id,null))/count(distinct pos_id),4) dish_90005838_bill_rate,
        round(count(distinct if(dish_code='09040051',pos_id,null))/count(distinct pos_id),4) dish_09040051_bill_rate,
        round(count(distinct if(dish_code='90002360',pos_id,null))/count(distinct pos_id),4) dish_90002360_bill_rate,
        round(count(distinct if(dish_code='70002027',pos_id,null))/count(distinct pos_id),4) dish_70002027_bill_rate,
        round(count(distinct if(dish_code='90006026',pos_id,null))/count(distinct pos_id),4) dish_90006026_bill_rate,
        round(count(distinct if(dish_code='01060061',pos_id,null))/count(distinct pos_id),4) dish_01060061_bill_rate,
        round(count(distinct if(dish_code='90003985',pos_id,null))/count(distinct pos_id),4) dish_90003985_bill_rate,
        round(count(distinct if(dish_code='90006007',pos_id,null))/count(distinct pos_id),4) dish_90006007_bill_rate,
        round(count(distinct if(dish_code='90006242',pos_id,null))/count(distinct pos_id),4) dish_90006242_bill_rate,
        round(count(distinct if(dish_code='09040197',pos_id,null))/count(distinct pos_id),4) dish_09040197_bill_rate,
        round(count(distinct if(dish_code='90006019',pos_id,null))/count(distinct pos_id),4) dish_90006019_bill_rate,
        round(count(distinct if(dish_code='90003956',pos_id,null))/count(distinct pos_id),4) dish_90003956_bill_rate,
        round(count(distinct if(dish_code='90005749',pos_id,null))/count(distinct pos_id),4) dish_90005749_bill_rate,
        round(count(distinct if(dish_code='90004569',pos_id,null))/count(distinct pos_id),4) dish_90004569_bill_rate,
        round(count(distinct if(dish_code='90006006',pos_id,null))/count(distinct pos_id),4) dish_90006006_bill_rate,
        round(count(distinct if(dish_code='90006175',pos_id,null))/count(distinct pos_id),4) dish_90006175_bill_rate,
        round(count(distinct if(dish_code='90004644',pos_id,null))/count(distinct pos_id),4) dish_90004644_bill_rate,
        round(count(distinct if(dish_code='90005526',pos_id,null))/count(distinct pos_id),4) dish_90005526_bill_rate,
        round(count(distinct if(dish_code='90004071',pos_id,null))/count(distinct pos_id),4) dish_90004071_bill_rate,
        round(count(distinct if(dish_code='90006034',pos_id,null))/count(distinct pos_id),4) dish_90006034_bill_rate,
        round(count(distinct if(dish_code='90005986',pos_id,null))/count(distinct pos_id),4) dish_90005986_bill_rate,
        round(count(distinct if(dish_code='90006014',pos_id,null))/count(distinct pos_id),4) dish_90006014_bill_rate,
        round(count(distinct if(dish_code='90006029',pos_id,null))/count(distinct pos_id),4) dish_90006029_bill_rate,
        round(count(distinct if(dish_code='90001517',pos_id,null))/count(distinct pos_id),4) dish_90001517_bill_rate,
        round(count(distinct if(dish_code='03010143',pos_id,null))/count(distinct pos_id),4) dish_03010143_bill_rate,
        round(count(distinct if(dish_code='90006025',pos_id,null))/count(distinct pos_id),4) dish_90006025_bill_rate,
        round(count(distinct if(dish_code='90004263',pos_id,null))/count(distinct pos_id),4) dish_90004263_bill_rate,
        round(count(distinct if(dish_code='01060064',pos_id,null))/count(distinct pos_id),4) dish_01060064_bill_rate,
        round(count(distinct if(dish_code='90006033',pos_id,null))/count(distinct pos_id),4) dish_90006033_bill_rate,
        round(count(distinct if(dish_code='03010019',pos_id,null))/count(distinct pos_id),4) dish_03010019_bill_rate,
        round(count(distinct if(dish_code='90005998',pos_id,null))/count(distinct pos_id),4) dish_90005998_bill_rate,
        round(count(distinct if(dish_code='90003502',pos_id,null))/count(distinct pos_id),4) dish_90003502_bill_rate
    FROM  
    base a 
    INNER JOIN 
    edw_prd.dwd_trd_order_di b ON a.mbr_id=b.mbr_id
    WHERE b.ds>=20230101
    GROUP BY b.mbr_id
)

SELECT 
    t1.*
    ,t2.mbr_level_code
    ,t2.belong_store_code
    ,t2.area_city_id
    ,t2.pro_id
    ,t2.age_stage
    ,t2.mbr_sex_code
    ,store_last_30_day_bill_count,store_last_30_day_bill_money,store_last_30_day_bill_money_avg
    ,store_last_90_day_bill_count,store_last_90_day_bill_money,store_last_90_day_bill_money_avg
    ,store_last_365_day_bill_count,store_last_365_day_bill_money,store_last_365_day_bill_money_avg
    ,overall_sleeping_days
    ,last_365_day_team_building_bill_count
    ,last_365_day_children_bill_count
    ,last_365_bill_avg_interval_days
    ,is_stu
    ,person_cou_avg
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



select * from 
alg_prd.ads_alg_user_profile
where ds=MAX_PT('alg_prd.ads_alg_user_profile') and mbr_mobile='17191200864'

SELECT * from 
edw_prd.dwd_trd_order_di
where ds>20250101 and mbr_id='n-134824233969280'


SELECT count(1) from fy002_mbrcls_feature_targetmbr_3003_1 limit 100

SELECT * from fy002_mbrcls_feature_targetmbr_3003_1 limit 1000