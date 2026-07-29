--@exclude_input=alg_prd.ads_alg_mbr_label_rec_df
--@exclude_input=volce_cdp.ads_alg_dish_recommend_df
--odps sql 
--********************************************************************--
--创建时间:2025-11-17 10:27:06
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with users as (
    SELECT 
        a.mbr_id,model_name,dish_label,
        case when dish_label<=3014 then dish_label
            when dish_label='3015' then '3003'
            when dish_label='3016' then '3009'
            when dish_label='3017' then '3012'
            when dish_label='3018' then '3001'
            when dish_label='3019' then '3002'
            when dish_label='3020' then '3004'
            when dish_label='3021' then '3005'
            when dish_label='3022' then '3006'
            when dish_label='3023' then '3007'
            when dish_label='3024' then '3008'
            when dish_label='3025' then '3010'
            when dish_label='3026' then '3011'
            when dish_label='3027' then '3013'
            when dish_label='3028' then '3014' END AS dish_label_
    FROM
        alg_prd.ads_alg_mbr_label_rec_df a 
    WHERE ds='${t-2}' 
    GROUP BY a.mbr_id,dish_label,model_name

    -- SELECT 
    --     a.mbr_id,'rule_rate_80' model_name,mbr_label as dish_label,
    --     case when mbr_label<=3014 then mbr_label
    --         when mbr_label='3015' then '3003'
    --         when mbr_label='3016' then '3009'
    --         when mbr_label='3017' then '3012'
    --         when mbr_label='3018' then '3001'
    --         when mbr_label='3019' then '3002'
    --         when mbr_label='3020' then '3004'
    --         when mbr_label='3021' then '3005'
    --         when mbr_label='3022' then '3006'
    --         when mbr_label='3023' then '3007'
    --         when mbr_label='3024' then '3008'
    --         when mbr_label='3025' then '3010'
    --         when mbr_label='3026' then '3011'
    --         when mbr_label='3027' then '3013'
    --         when mbr_label='3028' then '3014' END AS dish_label_
    -- FROM
    --     volce_cdp.ads_alg_dish_recommend_df a 
    -- WHERE ds='${t-2}' 
    -- GROUP BY a.mbr_id,mbr_label
)
,base_1 as (
    SELECT 
        a.mbr_id,dish_label,model_name,a.dish_code,dish_label_
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN users b ON a.mbr_id=b.mbr_id
    INNER JOIN (
        SELECT pos_store_id,bill_no,mbr_id,dish_code
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds ='${bizdate}'
        GROUP BY pos_store_id,bill_no,mbr_id,dish_code
    )d ON a.pos_store_id=d.pos_store_id and a.bill_no=d.bill_no and a.mbr_id=d.mbr_id
    where ds='${bizdate}'
    GROUP BY a.mbr_id,dish_label,model_name,a.dish_code,dish_label_
),
base_2 as (
    SELECT 
        a.mbr_id,a.dish_label
    FROM
        base_1 a
    INNER JOIN 
    (
        select dish_code,dish_category_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
        group by dish_code,dish_category_code
        UNION 
        SELECT dish_code,dish_category_code
        FROM udi.src_feishu_dish_category_df
        WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') and dish_category_code not in ('3003')
        GROUP BY dish_code,dish_category_code
    )b ON a.dish_code=b.dish_code AND a.dish_label_=b.dish_category_code
    GROUP BY a.mbr_id,a.dish_label
)

INSERT OVERWRITE TABLE alg_prd.dws_alg_mbrlabel_recommend_show_evaluation_di PARTITION(ds='${bizdate}')
SELECT 
    a.mbr_id
    ,a.dish_label
    ,if(b.mbr_id is not null,1,0) as is_mbr_label
    ,a.model_name
FROM (
    select mbr_id,dish_label,model_name
    from base_1 
    GROUP BY mbr_id,dish_label,model_name
)a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id and a.dish_label=b.dish_label


-- DROP TABLE dws_alg_mbrlabel_recommend_show_evaluation_di;
-- CREATE TABLE IF NOT EXISTS dws_alg_mbrlabel_recommend_show_evaluation_di(
-- 	mbr_id STRING COMMENT '会员ID',
--     mbr_label STRING COMMENT '会员标签',
--     is_mbr_label STRING COMMENT '是否符合会员标签',
--     model_name STRING COMMENT '模型名称'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='推荐用户标签准确率_推荐曝光');