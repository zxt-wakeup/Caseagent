--@exclude_input=alg_prd.dws_alg_mbr_label_rec_filter_model_res_df
--@exclude_input=alg_prd.ads_alg_user_taste_label_df
--odps sql 
--********************************************************************--
--创建时间:2025-11-26 11:25:43
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with rate_80 as (
    SELECT a.mbr_id,dish_label,model_name,2 priority
    FROM 
    alg_prd.ads_alg_mbr_label_rec_pre_df a 
    LEFT ANTI JOIN (
        SELECT mbr_id,mbr_label
        from 
        alg_prd.dws_alg_mbr_label_rec_filter_model_res_df
        WHERE ds = '${bizdate}' and pct>90
    )b on a.mbr_id=b.mbr_id and a.dish_label=b.mbr_label
    WHERE ds = '${bizdate}' and model_name='rule_rate_80' and dish_label!=''
)
,add_user as (
    SELECT mbr_id,top1_dish_label as dish_label,model_name,1 priority
    FROM alg_prd.ads_alg_mbr_label_rec_multi_label_df
    WHERE ds = '${bizdate}' and nvl(mbr_id,'')!='' and nvl(top1_dish_label,'')!=''
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_mbr_label_rec_df PARTITION(ds,dish_label)
SELECT 
    mbr_id,model_name,'${bizdate}' as ds,dish_label
FROM 
(
    SELECT 
        mbr_id,dish_label,model_name,
        ROW_NUMBER() OVER(PARTITION BY mbr_id,dish_label ORDER BY priority) AS rn
    FROM (
        SELECT mbr_id,dish_label,model_name,priority FROM rate_80
        UNION 
        SELECT mbr_id,dish_label,model_name,priority FROM add_user
    )t1
)t2
WHERE rn=1


-- SELECT mbr_id,dish_label,model_name,count(1) cnt
--     FROM 
--     alg_prd.ads_alg_mbr_label_rec_pre_df
--     WHERE ds = '${bizdate}' 
-- GROUP BY mbr_id,dish_label,model_name
-- ORDER BY cnt DESC

-- SELECT model_name,count(1) cnt
-- FROM alg_prd.ads_alg_mbr_label_rec_multi_label_df
-- WHERE ds = '${bizdate}'
-- GROUP BY model_name


-- drop table ads_alg_mbr_label_rec_multi_label_df;
-- CREATE TABLE IF NOT EXISTS ads_alg_mbr_label_rec_multi_label_df(
-- 	mbr_id STRING COMMENT '会员id',
--     top1_dish_label STRING COMMENT '菜品口味标签top1',
--     top2_dish_label STRING COMMENT '菜品口味标签top2',
--     top3_dish_label STRING COMMENT '菜品口味标签top3'
-- ) 
-- PARTITIONED BY (ds STRING, model_name STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='用户口味推荐结果表_多标签预测');

-- SELECT top1_dish_label,count(1) cnt
-- FROM alg_prd.ads_alg_mbr_label_rec_multi_label_df
-- WHERE ds = '${bizdate}'
-- GROUP BY top1_dish_label
-- ORDER BY cnt DESC 