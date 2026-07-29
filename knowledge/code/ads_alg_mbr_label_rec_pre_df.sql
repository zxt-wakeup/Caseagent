--@exclude_input=alg_prd.ai_marking_mbr_uplift_record
--odps sql 
--********************************************************************--
--创建时间:2025-11-24 11:41:45
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH rate_80 as (
    select mbr_id,dish_category_code dish_label,'rule_rate_80' model_name,total_pos_cnt
    from volce_cdp.ads_cdp_mbr_order_dish_preference_df
    where ds = '${bizdate}'
    and is_pref_flag = 1 and dish_category_code!=''
)
,add_user as (
    SELECT mbr_id
        ,'' dish_label
        ,'rule_poscnt_10' model_name
        ,max(bill_cnt) bill_cnt
    FROM 
    (
        select mbr_id,bill_cnt
        from alg_prd.ads_alg_user_trd_order_profile
        WHERE ds = '${bizdate}' and bill_cnt>=10
        UNION 
        SELECT mbr_id,0
        FROM alg_prd.ai_marking_mbr_uplift_record
        WHERE ds >= '${t_3}' and type='select'
    )a
    LEFT ANTI JOIN rate_80 b
    ON a.mbr_id = b.mbr_id
    GROUP BY mbr_id
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_mbr_label_rec_pre_df PARTITION(ds='${bizdate}')
SELECT mbr_id,dish_label,model_name,total_pos_cnt
FROM rate_80
UNION 
SELECT mbr_id,dish_label,model_name,bill_cnt
FROM add_user;


-- ALTER TABLE alg_prd_dev.ads_alg_mbr_label_rec_pre_df CHANGE COLUMN model_name model_name STRING ;

-- CREATE TABLE IF NOT EXISTS ads_alg_mbr_label_rec_pre_df(
-- 	mbr_id STRING COMMENT '会员id',
--     dish_label STRING COMMENT '菜品口味标签',
--     model_name STRING COMMENT '模型名称'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='用户口味推荐基础表');