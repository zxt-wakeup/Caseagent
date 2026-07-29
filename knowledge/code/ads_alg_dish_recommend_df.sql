--@exclude_input=alg_prd.dws_alg_dish_recommend_model_res_df
 --********************************************************************--
--创建时间:2025-08-13 16:29:56
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SET odps.sql.mapper.split.size=64;
set odps.stage.reducer.num=999;
set odps.service.mode=off;

set odps.stage.mapper.mem=4096;
set odps.stage.reducer.mem=4096;
set odps.stage.joiner.mem=4096;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;

WITH base_data AS (
    SELECT
    dish_category_code as mbr_label,
    CONCAT('[',
        CONCAT_WS(',',
        MAX(CASE WHEN rank = 1 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 2 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 3 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 4 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 5 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 6 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 7 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 8 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 9 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}')  else CONCAT('{"dish_code":"', 0, '","score":', 0, '}') END),
        MAX(CASE WHEN rank = 10 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 11 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 12 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 13 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 14 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 15 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 16 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 17 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 18 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 19 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END),
        MAX(CASE WHEN rank = 20 THEN CONCAT('{"dish_code":"', dish_code, '","score":', pos_cnt, '}') else CONCAT('{"dish_code":"', 0, '","score":', 0, '}')  END)
        ),
    ']') AS dish_rank,
    CONCAT_WS(',',
        MAX(CASE WHEN rank = 1 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 2 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 3 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 4 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 5 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 6 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 7 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 8 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 9 THEN dish_code  else '0' END),
        MAX(CASE WHEN rank = 10 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 11 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 12 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 13 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 14 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 15 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 16 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 17 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 18 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 19 THEN dish_code else '0'  END),
        MAX(CASE WHEN rank = 20 THEN dish_code else '0'  END)
    ) AS dish_rank_str 
    FROM (
        SELECT
            dish_category_code,
            dish_code,
            pos_cnt,rank
        FROM alg_prd.ads_alg_dish_sales_rank_df
        WHERE ds = MAX_PT('alg_prd.ads_alg_dish_sales_rank_df')
            AND rank <= 20
    ) t
    GROUP BY dish_category_code
),
dish_rank as (
    SELECT case 
            when mbr_label='3001' then '3018'
            when mbr_label='3002' then '3019'
            when mbr_label='3003' then '3015'
            when mbr_label='3004' then '3020'
            when mbr_label='3005' then '3021'
            when mbr_label='3006' then '3022'
            when mbr_label='3007' then '3023'
            when mbr_label='3008' then '3024'
            when mbr_label='3009' then '3016'
            when mbr_label='3010' then '3025'
            when mbr_label='3011' then '3026'
            when mbr_label='3012' then '3017'
            when mbr_label='3013' then '3027'
            when mbr_label='3014' then '3028'  END AS mbr_label,
        dish_rank,
        dish_rank_str
    FROM base_data
),
recommend as (
    SELECT mbr_id,mbr_label,dish_rank,dish_rank_str,mbr_model as model_name
    FROM alg_prd.ads_alg_dish_recommend_model_res_df
    WHERE ds='${bizdate}'
)
,lookalike as (
    SELECT 
        a.mbr_id,
        a.mbr_label,
        dish_rank,
        dish_rank_str,
        model_name
    FROM (
        SELECT mbr_id,mbr_label,model_name
        FROM 
        alg_prd.ads_alg_user_taste_label_df
        where ds = MAX_PT('alg_prd.ads_alg_user_taste_label_df')
    )a 
    LEFT JOIN dish_rank b ON a.mbr_label = b.mbr_label
)
,res as (
    -- lookalike
    SELECT mbr_id,mbr_label,dish_rank,dish_rank_str,model_name FROM lookalike
    UNION 

    -- lgb
    SELECT mbr_id,mbr_label,dish_rank,dish_rank_str,model_name FROM recommend
    
)

INSERT OVERWRITE TABLE alg_prd.ads_alg_dish_recommend_df PARTITION (ds,mbr_label)
SELECT mbr_id,
    model_name,
    dish_rank,
    dish_rank_str,
    0 AS row_id,
    '${bizdate}' as ds,
    mbr_label
FROM res;

INSERT OVERWRITE TABLE volce_cdp.ads_alg_dish_recommend_df PARTITION (ds='${bizdate}')
SELECT 
    mbr_id,
    mbr_label,
    dish_rank,
    dish_rank_str,
    row_id
FROM (
    SELECT mbr_id,
    mbr_label,
    dish_rank,
    dish_rank_str,
    ROW_NUMBER() OVER () AS row_id
    FROM alg_prd.ads_alg_dish_recommend_df a
    WHERE a.ds = '${bizdate}' 
)t;
