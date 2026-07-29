--odps sql 
--********************************************************************--
--create time:2025-10-23 15:18:06
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH 

company as(
SELECT sap_code AS sap_store_id,arrival_period as leading_time 
FROM udi.src_gyl_t_base_organization_df where ds=MAX_PT('udi.src_gyl_t_base_organization_df'))
,material as(
    select pos_store_id,store_name,material_code,material_name,work_time,sap_store_id,parent_category_name, spec,       
        GET_JSON_OBJECT(spec, '$.spec[0].business_type') AS business_type,
        GET_JSON_OBJECT(spec, '$.spec[0].new_business_type') AS new_business_type
    from argo_2.dwd_jxc_store_material_base_df
    where ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
)

,is_busi_day as (
    select pos_store_id,material_code,is_deal_busi_day,day_nums
    from argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf
    where ds  = MAX_PT('argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf')
)
,cut_off as (
    select pos_store_id,material_code,cutoff_flag
    from argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf
    where ds = MAX_PT('argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf')
)
,
base_data as (
select         
        a.pos_store_id,store_name,
        a.material_code,material_name,
        a.work_time,
        b.leading_time,
        spec,
        business_type,
        new_business_type,
        nvl(c.is_deal_busi_day,'') as is_deal_busi_day,
        nvl(c.day_nums,1 ) as day_nums,
        a.parent_category_name,
        nvl(d.cutoff_flag,0) as cutoff_flag,
        '${today}' as calc_date
        from material a 
        left join company b
        on a.sap_store_id = b.sap_store_id
        left join is_busi_day c 
        on a.pos_store_id = c.pos_store_id
        and a.material_code = c.material_code
        left join cut_off d 
        on a.pos_store_id = d.pos_store_id
        and a.material_code = d.material_code
)

,zs_flag_calculation AS (
   SELECT 
        pos_store_id,store_name,material_name,
        material_code,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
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
    FROM 
        base_data
)
,leading_time_calculation AS (
    SELECT 
        pos_store_id,store_name,
        material_code,material_name,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
        leading_time,
        business_type,
        calc_date,
        ZS_flag,
        parent_category_name,
        cutoff_flag,
        new_business_type,
        CAST(leading_time AS INT) + CAST(work_time AS INT) AS leading_time_new
    FROM 
        zs_flag_calculation
)
-- ,final_date_calculation AS (
--     SELECT 
--         pos_store_id,
--         material_code,
--         work_time,
--         day_nums,
--         is_deal_busi_day,
--         spec,
--         leading_time,
--         business_type,
--         calc_date,
--         ZS_flag,
--         leading_time_new,
--         parent_category_name,
--         cutoff_flag,
--         new_business_type,
--         CASE 
--             WHEN is_deal_busi_day = '是' 
--             then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + CAST(day_nums AS INT),'dd'),'yyyymmdd')
--             WHEN ZS_flag = 'true' 
--             then TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new ,'dd'),'yyyymmdd')
--             ELSE TO_CHAR(DATEADD(TO_DATE(calc_date,'yyyymmdd'),leading_time_new + 1,'dd'),'yyyymmdd')
--         END AS biz_date
--     FROM 
--         leading_time_calculation
-- )

-- --,table1 as (

-- SELECT 
--     a.pos_store_id,
--     a.material_code,
--     a.work_time,
--     a.day_nums,
--     a.is_deal_busi_day,
--     --a.spec,
--     a.leading_time,
--     a.business_type,
--     --a.calc_date,
--     CASE 
--         -- 如果order_type为'早截单'或满足ZS_flag条件，则biz_date加1天
--         -- 同时满足两个条件时加2天
--         WHEN a.cutoff_flag = 1 AND (a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是')
--         THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),2,'dd'),'yyyymmdd')
        
--         -- 单独满足早截单条件
--         WHEN a.cutoff_flag = 1
--         THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
        
--         -- 单独满足ZS_flag条件
--         WHEN a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是' and a.parent_category_name in('保鲜','果蔬')
--         THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
--         -- 默认情况
--         WHEN a.ZS_flag = 'true' AND a.is_deal_busi_day<>'是' and new_business_type = '物流'
--         and a.parent_category_name in('酒水')
--             THEN TO_CHAR(DATEADD(TO_DATE(a.biz_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
--         ELSE a.biz_date
--     END AS final_date,
--     a.ZS_flag,
--     --a.leading_time_new,
--     a.cutoff_flag,
--     --b.order_type,
--     a.parent_category_name
-- FROM final_date_calculation a


,final_date_calculation AS (
    SELECT 
        pos_store_id,store_name,
        material_code,material_name,
        work_time,
        day_nums,
        is_deal_busi_day,
        spec,
        leading_time,
        business_type,
        calc_date,
        ZS_flag,
        leading_time_new,
        parent_category_name,
        cutoff_flag,
        new_business_type,

        -- 到货日：早截单 + 交货周期 + 1；非早截单 + 交货周期
        TO_CHAR(
            DATEADD(
                TO_DATE(calc_date, 'yyyymmdd'),
                leading_time_new + CASE WHEN cutoff_flag = 1 THEN 1 ELSE 0 END,
                'dd'
            ),
            'yyyymmdd'
        ) AS arrival_date
    FROM leading_time_calculation
)
INSERT OVERWRITE TABLE argo_2.ads_algo_strategy_final_date_df PARTITION (ds = '${todayhh}') 
SELECT 
    a.pos_store_id,
    a.material_code,
    a.work_time,
    a.day_nums,
    a.is_deal_busi_day,
    a.leading_time,
    a.business_type,

    CASE
        -- 直送有配置：到货日 + day_nums
        WHEN a.ZS_flag = 'true'
         AND a.is_deal_busi_day = '是'
        THEN TO_CHAR(
            DATEADD(
                TO_DATE(a.arrival_date, 'yyyymmdd'),
                NVL(CAST(a.day_nums AS INT), 0),
                'dd'
            ),
            'yyyymmdd'
        )

        -- 直送没配置：到货日 + 0
        WHEN a.ZS_flag = 'true'
         AND a.is_deal_busi_day <> '是'
        THEN a.arrival_date

        -- 非直送或空，有配置：到货日 + day_nums
        WHEN NVL(a.ZS_flag, '') <> 'true'
         AND a.is_deal_busi_day = '是'
        THEN TO_CHAR(
            DATEADD(
                TO_DATE(a.arrival_date, 'yyyymmdd'),
                NVL(CAST(a.day_nums AS INT), 0),
                'dd'
            ),
            'yyyymmdd'
        )

        -- 非直送或空，没配置：到货日 + 1
        ELSE TO_CHAR(
            DATEADD(
                TO_DATE(a.arrival_date, 'yyyymmdd'),
                1,
                'dd'
            ),
            'yyyymmdd'
        )
    END AS final_date,

   -- a.arrival_date,
    a.ZS_flag,
    a.cutoff_flag,
    a.parent_category_name
FROM final_date_calculation a




;




-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_algo_strategy_final_date_df(
-- 	pos_store_id STRING COMMENT '物料名称',
-- 	 material_code STRING,
-- 	 work_time DOUBLE,
-- 	 day_nums STRING,
-- 	 is_deal_busi_day STRING,
-- 	 leading_time DOUBLE,
-- 	 business_type STRING,
-- 	 final_date STRING COMMENT '实际可用日',
-- 	 zs_flag STRING COMMENT '是否直送',
-- 	 cutoff_flag INT COMMENT '早截单标签，1:早截单',
-- 	 parent_category_name STRING COMMENT '一级类目名称'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='实际可用日数据') 
-- LIFECYCLE 60;