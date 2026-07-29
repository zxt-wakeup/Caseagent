--@exclude_input=alg_prd.dws_alg_dish_recommend_model_res_df
--odps sql 
--********************************************************************--
--创建时间:2025-11-27 20:05:15
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SET odps.sql.mapper.memory=16384;
SET odps.sql.reducer.memory=32768;
SET odps.sql.joiner.memory=16384;
SET odps.sql.mapper.split.size=128;
SET odps.sql.reducer.instances=999;
SET odps.sql.mapper.instances=999;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;


INSERT OVERWRITE TABLE alg_prd.ads_alg_dish_recommend_model_res_df PARTITION (ds,mbr_label)
WITH base as (
    SELECT a.*
        ,ROW_NUMBER() OVER (PARTITION BY a.mbr_id,mbr_label ORDER BY model_score DESC ) AS rn
    FROM (
        SELECT a.mbr_id
            ,dish_code
            ,model_score
            ,a.mbr_label
            ,model_name
        FROM (
            SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY mbr_label,mbr_id,dish_code ORDER BY ds DESC ) AS rec_rn
            FROM alg_prd.dws_alg_dish_recommend_model_res_df
            WHERE ds >= '${t_7}'
        )a
        WHERE rec_rn = 1
    )a 
    INNER JOIN (
        SELECT mbr_id,dish_label
        FROM alg_prd.ads_alg_mbr_label_rec_df
        WHERE ds = '${bizdate}'
    )b ON a.mbr_id = b.mbr_id and a.mbr_label = b.dish_label
    ORDER BY mbr_label,a.mbr_id,model_score DESC
)

SELECT mbr_id,max(model_name) model_name,
    CONCAT('[', 
        CONCAT_WS(',', COLLECT_LIST(CONCAT('{"dish_code":"', dish_code, '","score":', model_score, '}'))), 
        ']') AS dish_rank,
    CONCAT_WS(',', COLLECT_LIST(dish_code)) AS dish_rank_str,
    '${bizdate}' as ds,
    mbr_label
FROM base
WHERE rn<=10
GROUP BY mbr_id,mbr_label


-- CREATE TABLE IF NOT EXISTS ads_alg_dish_recommend_model_res_df(
-- 	mbr_id STRING COMMENT '会员id',
--     mbr_model STRING COMMENT '模型名称',
--     dish_rank STRING COMMENT '菜品推荐列表',
--     dish_rank_str STRING COMMENT '菜品推荐列表-简化'
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 mbr_label STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品推荐模型结果表')
-- LIFECYCLE 10;
-- ;