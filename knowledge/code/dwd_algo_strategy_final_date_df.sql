--odps sql 
--********************************************************************--
--create time:2025-10-22 13:41:27
--********************************************************************--
-- create table if not EXISTS argo_2.dwd_algo_strategy_final_date_df(
--     pos_store_id STRING COMMENT 'pos门店id',
--     material_code STRING comment '物料编码',
--     work_time DOUBLE comment '日期',
--     day_nums STRING comment '天数',
--     is_deal_busi_day STRING comment '是否处理业务日',
--     leading_time DOUBLE comment '到货周期（D+0）',
--     business_type STRING comment '业务类型：ZS/FZS',
--     final_date STRING COMMENT '实际可用日',
--     zs_flag STRING COMMENT '是否直送',
--     cutoff_flag INT COMMENT '早截单标签，1:早截单',
--     parent_category_name STRING COMMENT '一级类目名称'
-- )
-- COMMENT '实际可用日数据'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- )
-- LIFECYCLE 60;


WITH base_data AS (
    SELECT 
        pos_store_id,
        material_code,
        work_time,
        spec,
        logistic,
        GET_JSON_OBJECT(logistic, '$.leading_time') AS leading_time,
        GET_JSON_OBJECT(spec, '$.spec[0].business_type') AS business_type,
        GET_JSON_OBJECT(spec, '$.spec[0].new_business_type') AS new_business_type,
        is_deal_busi_day,
        day_nums,
        '${today}' as calc_date,
        parent_category_name,
        cutoff_flag
    FROM argo_2.dwd_strategy_inputdata_merge_hf
    WHERE ds = '${todayhh}'
),
zs_flag_calculation AS (
   SELECT 
        pos_store_id,
        material_code,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
        logistic,
        leading_time,
        business_type,
        calc_date,
        parent_category_name,
        cutoff_flag,
        new_business_type,
        CASE 
            WHEN business_type='ZS'
            THEN 'true'
            ELSE 'false'
        END AS ZS_flag
    FROM base_data
),
leading_time_calculation AS (
    SELECT 
        pos_store_id,
        material_code,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
        logistic,
        leading_time,
        business_type,
        calc_date,
        ZS_flag,
        parent_category_name,
        cutoff_flag,
        new_business_type,
        CAST(leading_time AS INT) + CAST(work_time AS INT) AS leading_time_new
    FROM zs_flag_calculation
),
final_date_calculation AS (
    SELECT 
        pos_store_id,
        material_code,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
        logistic,
        leading_time,
        business_type,
        calc_date,
        ZS_flag,
        leading_time_new,
        parent_category_name,
        cutoff_flag,
        new_business_type,
        CASE 
            WHEN is_deal_busi_day = '是' 
            then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + CAST(day_nums AS INT),'dd'),'yyyymmdd')
            WHEN ZS_flag = 'true' 
            then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new ,'dd'),'yyyymmdd')
            ELSE TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + 1,'dd'),'yyyymmdd')
        END AS biz_date
    FROM leading_time_calculation
)


insert overwrite table argo_2.dwd_algo_strategy_final_date_df PARTITION (ds = '${todayhh}') 
SELECT 
    a.pos_store_id,
    a.material_code,
    a.work_time,
    a.day_nums,
    a.is_deal_busi_day,
    a.leading_time,
    a.business_type,
    CASE 
        -- 如果order_type为'早截单'或满足ZS_flag条件，则biz_date加1天
        -- 同时满足两个条件时加2天
        WHEN a.cutoff_flag = 1 AND (a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是')
        THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),2,'dd'),'yyyymmdd')
        
        -- 单独满足早截单条件
        WHEN a.cutoff_flag = 1
        THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
        
        -- 单独满足ZS_flag条件
        WHEN a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是' and a.parent_category_name in('保鲜','果蔬')
        THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
        -- 默认情况
        WHEN a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是' and new_business_type = '物流'
        and a.parent_category_name in('酒水')
            THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
        ELSE a.biz_date
    END AS final_date,
    a.ZS_flag,
    a.cutoff_flag,
    a.parent_category_name
FROM final_date_calculation a
;

