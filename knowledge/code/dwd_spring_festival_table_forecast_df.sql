--odps sql 
--********************************************************************--
--创建时间:2026-01-27 14:51:31
--创建者:童尧-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 获取过去两天的预测和真实桌数
WITH hist_table AS
(
    SELECT  
        a.store_code,
        a.forecast_date,
        (b.act_table_num - a.forecast_qty) / a.forecast_qty AS fcst_bias,
        CASE -- 对于连续2天桌数偏差一直在+10%以上或-10%以下的预测做修正
            WHEN (b.act_table_num - a.forecast_qty) / a.forecast_qty < -0.1 THEN -1
            WHEN (b.act_table_num - a.forecast_qty) / a.forecast_qty > 0.1 THEN 1
            ELSE 0
        END AS fcst_flag,
        ((b.act_table_num / a.refe_base) - a.final_coef) AS coef_bias,  -- 系数偏差
        CASE -- 对于连续2天系数偏差一直在+0.1以上或-0.1以下的系数做修正
            WHEN ((b.act_table_num / a.refe_base) - a.final_coef) < -0.1 THEN -1
            WHEN ((b.act_table_num / a.refe_base) - a.final_coef) > 0.1 THEN 1
            ELSE 0
        END AS coef_flag
    FROM alg_prd.dwd_spring_festival_table_forecast_df a
    LEFT JOIN (
        SELECT 
            ds
            ,store_code
            ,SUM(real_qty) AS act_table_num                                      
        FROM     
            alg_prd.ods_forecast_sale_table_basedata_di                         
        WHERE    
            ds > '${last_7}'
        GROUP BY ds, store_code
        ) b
    ON b.store_code = a.store_code AND b.ds = a.forecast_date
    WHERE a.ds = '${yesterday}'
        AND a.forecast_date >= '${yesterday}' AND a.forecast_date < '${today}' -- 过去两天的数据
)
,hist_table_one AS
(
    SELECT  
        a.store_code,
        a.forecast_date,
        (b.act_table_num - a.forecast_qty) / a.forecast_qty AS fcst_bias,
        CASE -- 对于1天桌数偏差一直在+20%以上或-20%以下的预测做修正
            WHEN (b.act_table_num - a.forecast_qty) / a.forecast_qty < -0.2 THEN -1
            WHEN (b.act_table_num - a.forecast_qty) / a.forecast_qty > 0.2 THEN 1
            ELSE 0
        END AS fcst_flag,
        ((b.act_table_num / a.refe_base) - a.final_coef) AS coef_bias,  -- 系数偏差
        CASE -- 对于1天系数偏差一直在+0.2以上或-0.2以下的系数做修正
            WHEN ((b.act_table_num / a.refe_base) - a.final_coef) < -0.2 THEN -1
            WHEN ((b.act_table_num / a.refe_base) - a.final_coef) > 0.2 THEN 1
            ELSE 0
        END AS coef_flag
    FROM alg_prd.dwd_spring_festival_table_forecast_df a
    LEFT JOIN (
        SELECT 
            ds
            ,store_code
            ,SUM(real_qty) AS act_table_num                                      
        FROM     
            alg_prd.ods_forecast_sale_table_basedata_di                         
        WHERE    
            ds > '${last_7}'
        GROUP BY ds, store_code
        ) b
    ON b.store_code = a.store_code AND b.ds = a.forecast_date
    WHERE a.ds = '${yesterday}'
        AND a.forecast_date = '${bizdate}' -- 过去一天的数据
)

-- 找出两天预测偏差同向的数据，并计算平均偏差
-- ,adjust_fcst AS
-- (
--     SELECT *
--     FROM (
--         SELECT 
--             a.store_code,
--             ROUND(AVG(a.fcst_bias), 2) AS adjust_ratio,
--             SUM(a.fcst_flag) AS fcst_flag
--         FROM hist_table a
--         GROUP BY a.store_code
--         ) b
--    WHERE b.fcst_flag IN (-2, 2)
-- )

-- 根据系数的偏差，进行系数调整
,adjust_coef AS
(
    SELECT *
    FROM (
        SELECT 
            a.store_code,
            ROUND(AVG(a.coef_bias), 4) AS adjust_coef,
            SUM(a.coef_flag) AS coef_flag
        FROM hist_table a
        GROUP BY a.store_code
        ) b
    WHERE b.coef_flag IN (-2, 2)
    -- WHERE b.coef_flag IN (2)
)
,adjust_coef_one AS
(
    SELECT *
    FROM (
        SELECT 
            a.store_code,
            ROUND(AVG(a.coef_bias), 4) AS adjust_coef,
            SUM(a.coef_flag) AS coef_flag
        FROM hist_table_one a
        GROUP BY a.store_code
        ) b
    WHERE b.coef_flag IN (-1, 1)
)


,result AS 
(
    SELECT 
        a.forecast_date,
        a.store_code,
        a.city_name,
        a.prov_name,
        a.refe_base,
        a.final_coef,
        a.forecast_qty,
        a.store_coef,
        a.city_coef,
        a.prov_coef,
        a.country_coef,

        -- 修正预测桌数
        CASE
            WHEN a.forecast_date >= '${today}' AND a.forecast_date NOT IN ('20260303') AND c.adjust_coef IS NOT NULL THEN
            -- WHEN a.forecast_date >= '${today}' AND a.forecast_date <= '${today+2}' AND a.forecast_date NOT IN ('20260216', '20260217')
            --  CAST(ROUND(a.refe_base * (a.final_coef + c.adjust_coef/2) * NVL(a.hour_coef, 1), 0) AS INT)
             CAST(ROUND(a.refe_base * (a.final_coef + c.adjust_coef/2), 0) AS INT)
            WHEN a.forecast_date >= '${today}' AND a.forecast_date NOT IN ('20260303') AND d.adjust_coef IS NOT NULL THEN
             CAST(ROUND(a.refe_base * (a.final_coef + d.adjust_coef/2), 0) AS INT)
            ELSE
             a.forecast_qty
        END AS adjust_forecast_qty,
        -- a.forecast_qty AS adjust_forecast_qty,

        -- 修正预测系数
        CASE
            WHEN a.forecast_date >= '${today}' AND a.forecast_date NOT IN ('20260303') AND c.adjust_coef IS NOT NULL THEN
             ROUND((a.final_coef + c.adjust_coef/2), 4)
            WHEN a.forecast_date >= '${today}' AND a.forecast_date NOT IN ('20260303') AND d.adjust_coef IS NOT NULL THEN
             ROUND((a.final_coef + d.adjust_coef/2), 4)
            ELSE
             a.final_coef
        END AS adjust_final_coef,
        -- a.final_coef AS adjust_final_coef,

        a.hour_coef
    FROM alg_prd.dwd_spring_festival_table_forecast_df a
    -- LEFT JOIN adjust_fcst b
    -- ON a.store_code = b.store_code
    LEFT JOIN adjust_coef c
    ON a.store_code = c.store_code
    LEFT JOIN adjust_coef_one d
    ON a.store_code = d.store_code
    WHERE a.ds = '${yesterday}'
)

INSERT OVERWRITE TABLE alg_prd.dwd_spring_festival_table_forecast_df PARTITION(ds = '${bizdate}')
SELECT 
    forecast_date
    ,store_code
    ,city_name
    ,prov_name
    ,refe_base
    ,final_coef
    ,forecast_qty
    ,store_coef
    ,city_coef
    ,prov_coef
    ,country_coef
    ,adjust_forecast_qty
    ,adjust_final_coef
    ,hour_coef
FROM result
;



-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_spring_festival_table_forecast_df
--             (
--                 forecast_date     STRING   COMMENT '预测时间',
--                 store_code        STRING   COMMENT '门店CODE',
--                 city_name         STRING   COMMENT '城市名称',
--                 prov_name         STRING   COMMENT '省份名称',
--                 refe_base         DOUBLE   COMMENT '参考基数',
--                 final_coef        DOUBLE   COMMENT '最终系数',
--                 forecast_qty      DOUBLE   COMMENT '预测桌数',
--                 store_coef        DOUBLE   COMMENT '门店系数',
--                 city_coef         DOUBLE   COMMENT '城市系数',
--                 prov_coef         DOUBLE   COMMENT '省份系数',
--                 country_coef      DOUBLE   COMMENT '全国系数',
--                 adjust_forecast_qty  DOUBLE   COMMENT '调整后的预测桌数',
--                 adjust_final_coef    DOUBLE   COMMENT '调整后的预测系数'
--             ) 
-- COMMENT '春节期间的桌数预测'
-- PARTITIONED BY(ds STRING);

-- ALTER TABLE alg_prd_dev.dwd_spring_festival_table_forecast_df
-- ADD COLUMNS (hour_coef DOUBLE COMMENT '营业时间系数');
