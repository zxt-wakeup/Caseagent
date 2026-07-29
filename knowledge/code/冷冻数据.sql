--odps sql 
--********************************************************************--
--创建时间:2025-04-03 10:05:21
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select pos_store_id,material_code,work_time,spec,logistic,is_deal_busi_day,
GET_JSON_OBJECT(logistic,'$.leading_time') as leading_time,
GET_JSON_OBJECT(spec, '$.spec[0].business_type') as business_type
from alg_prd.dwd_strategy_inputdata_merge_di
where ds ='2025041610';


-- 定义变量 calc_date 为今天的日期，这里假设可以通过函数获取，如 current_date
WITH base_data AS (
    SELECT 
        pos_store_id,
        material_code,
        work_time,
        spec,
        logistic,
        GET_JSON_OBJECT(logistic, '$.leading_time') AS leading_time,
        GET_JSON_OBJECT(spec, '$.spec[0].business_type') AS business_type,
        -- 假设这里有 is_deal_busi_day 和 day_nums 字段
        is_deal_busi_day,
        day_nums,
        REPLACE(SUBSTR(GETDATE(),1,10),'-','') as calc_date
    FROM 
        alg_prd.dwd_strategy_inputdata_merge_di
    WHERE 
        ds = '2025041611'
)
,zs_flag_calculation AS (
   SELECT 
        *,
        CASE 
            WHEN business_type='ZS'
            THEN 'true'
            ELSE 'false'
        END AS ZS_flag
    FROM 
        base_data
)
,leading_time_calculation AS (
    SELECT 
        *,
        CAST(leading_time AS INT) + CAST(work_time AS INT) AS leading_time_new
    FROM 
        zs_flag_calculation
)
,final_date_calculation AS (
    SELECT 
        *,
        CASE 
            WHEN ZS_flag = 'true' 
            then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new,'dd'),'yyyymmdd')
            WHEN is_deal_busi_day = '是' 
            then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + CAST(day_nums AS INT),'dd'),'yyyymmdd')
            ELSE TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + 1,'dd'),'yyyymmdd')
        END AS biz_date
    FROM 
        leading_time_calculation
)
,table1 as (SELECT 
    pos_store_id,
    material_code,
    work_time,
    day_nums,is_deal_busi_day,
    spec,
    logistic,
    leading_time,
    business_type,
    ZS_flag,
    calc_date,
    leading_time_new,
    biz_date AS final_date
FROM 
    final_date_calculation
    )

select a.shop_id,a.material_code,a.final_date,a.order_type,b.final_date,b.ZS_flag,b.work_time,b.leading_time,
b.is_deal_busi_day,b.calc_date,b.day_nums
from alg_prd.ads_algo_material_recommend_check_df a 
left join table1 b
on a.material_code = b.material_code
and a.shop_id = b.pos_store_id
where a.ds = '2025041611'
and a.final_date <> b.final_date
;



WITH base_data AS (
    SELECT 
        pos_store_id,
        material_code,
        shop_name,
        parent_category_name,
        category_name,
        short_black,
        work_time,
        spec,
        logistic,
        new_material_flag,
        cutoff_flag,
        GET_JSON_OBJECT(logistic, '$.leading_time') AS leading_time,
        GET_JSON_OBJECT(spec, '$.spec[0].business_type') AS business_type,
        GET_JSON_OBJECT(spec, '$.spec[0].storage_type') AS storage_type,
        -- 假设这里有 is_deal_busi_day 和 day_nums 字段
        is_deal_busi_day,
        day_nums,
        REPLACE(SUBSTR(GETDATE(),1,10),'-','') as calc_date
    FROM 
        alg_prd.dwd_strategy_inputdata_merge_di
    WHERE 
        ds = '2025041611'
)

