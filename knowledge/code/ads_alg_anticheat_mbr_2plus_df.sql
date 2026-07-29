--odps sql 
--********************************************************************--
--创建时间:2025-07-21 16:29:25
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_mbr_2plus_df PARTITION(ds='${bizdate}')
SELECT 
    mbr_id,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.dev_cnt_90'),0) dev_cnt_90,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_bill_ratio'),0) store_bill_ratio,

    nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_30'),0) black_cnt_fr_30,
    if(nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_30'),0)>0,'是','否') is_fr_black_30,
    nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_60'),0) black_cnt_fr_60,
    if(nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_60'),0)>0,'是','否') is_fr_black_60,
    nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_90'),0) black_cnt_fr_90,
    if(nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_90'),0)>0,'是','否') is_fr_black_90,
    nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_180'),0) black_cnt_fr_180,
    if(nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_180'),0)>0,'是','否') is_fr_black_180,

    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_30_day_bill_count'),0) store_last_30_day_bill_count,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_60_day_bill_count'),0) store_last_60_day_bill_count,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_90_day_bill_count'),0) store_last_90_day_bill_count,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_180_day_bill_count'),0) store_last_180_day_bill_count,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0) store_last_365_day_bill_count,

    nvl(GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt_table'),0) pos_30_cnt_table,
    nvl(GET_JSON_OBJECT(pos_feature,'$.pos_60_cnt_table'),0) pos_60_cnt_table,
    nvl(GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt_table'),0) pos_90_cnt_table,
    nvl(GET_JSON_OBJECT(pos_feature,'$.pos_180_cnt_table'),0) pos_180_cnt_table,
    nvl(GET_JSON_OBJECT(mbr_feature,'$.last_365_day_bill_count'),0) last_365_day_bill_count

 
FROM alg_prd.ads_alg_user_profile 
WHERE ds = '${bizdate}'
    AND nvl(GET_JSON_OBJECT(mbr_feature,'$.store_last_365_day_bill_count'),0)>=2
    AND (nvl(GET_JSON_OBJECT(mbr_feature,'$.store_bill_ratio'),0)>=0.2 OR 
        nvl(GET_JSON_OBJECT(mbr_feature,'$.dev_cnt_90'),0) <=2 )
    -- AND nvl(GET_JSON_OBJECT(black_feature,'$.black_cnt_fr_90'),0) >0



-- DROP TABLE alg_prd.ads_alg_anticheat_mbr_2plus_df;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_alg_anticheat_mbr_2plus_df (
--     mbr_id STRING,
--     dev_cnt_90 STRING,
--     store_bill_ratio STRING,
--     black_cnt_fr_30 STRING,
--     is_fr_black_30 STRING,
--     black_cnt_fr_60 STRING,
--     is_fr_black_60 STRING,
--     black_cnt_fr_90 STRING,
--     is_fr_black_90 STRING,
--     black_cnt_fr_180 STRING,
--     is_fr_black_180 STRING,
--     store_last_30_day_bill_count STRING,
--     store_last_60_day_bill_count STRING,
--     store_last_90_day_bill_count STRING,
--     store_last_180_day_bill_count STRING,
--     store_last_365_day_bill_count STRING,
--     pos_30_cnt_table STRING,
--     pos_60_cnt_table STRING,
--     pos_90_cnt_table STRING,
--     pos_180_cnt_table STRING,
--     last_365_day_bill_count STRING
-- )
-- COMMENT '优质2+会员'
-- PARTITIONED BY (ds STRING)
-- TBLPROPERTIES ('comment'='user');