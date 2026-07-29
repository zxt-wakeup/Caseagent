--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--********************************************************************--
--创建时间:2026-05-25 20:36:33
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：进销存-外卖物料销量偏差预测表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间：    修改人：    修改内容：
--********************************************************************--


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df (
--     pos_store_id                         STRING COMMENT '门店ID',
--     store_name                           STRING COMMENT '门店名称',
--     material_code                        STRING COMMENT '物料编码',
--     material_name                        STRING COMMENT '物料名称',
--     material_base_unit_code              STRING COMMENT '基本单位编码',
--     adb_date                             STRING COMMENT '业务日期',
--     date_attribute                       STRING COMMENT '日期属性',
--     today_sales_quantity                 DOUBLE COMMENT '今日销售数量',
--     history_avg_sales_quantity           DOUBLE COMMENT '历史同期平均销售数量',
--     history_avg_sales_quantity_after     DOUBLE COMMENT '本时段后历史同期平均销售数量',
--     today_sales_deviation_rate           DOUBLE COMMENT '销售偏差率（今日/历史平均）',
--     today_sales_growth_rate              DOUBLE COMMENT '销售增长率（(今日-历史)/历史）',
--     today_sales_change                   DOUBLE COMMENT '销售变化量（今日-历史）',
--     forecast_today_sales_quantity        DOUBLE COMMENT '今日预测销售数量'
-- )
-- COMMENT '进销存-外卖物料销量偏差预测表'
-- PARTITIONED BY (ds STRING COMMENT '日期小时分区' yyyymmddhh)
-- ;

WITH takeaway_raw AS (
    SELECT  id
            ,pos_store_id
            ,store_name
            ,material_code
            ,material_name
            ,change_amount
            ,material_unit
            ,material_unit_code
            ,dish_num
            ,dish_info
            ,dish_bom_detail_id
            ,change_time
            ,platform
            ,hs
            ,dish_name
            ,dish_code
            ,spec_code
            ,order_ds
            ,order_hour
            ,date_attribute
    FROM    (
                SELECT  a.id
                        ,a.shop_id AS pos_store_id
                        ,a.shop_name AS store_name
                        ,a.material_code
                        ,a.material_name
                        ,-1*a.change_amount as change_amount
                        ,a.material_unit
                        ,a.material_unit_code
                        ,a.dish_num
                        ,a.dish_info
                        ,a.dish_bom_detail_id
                        ,a.change_time
                        ,a.platform
                        ,a.ds AS hs
                        ,CASE
                            WHEN a.dish_info LIKE '%-(%,%)%' THEN TRIM(SPLIT(a.dish_info, '-\\(')[0])
                            ELSE NULL
                        END AS dish_name
                        ,CASE
                            WHEN a.dish_info LIKE '%-(%,%)%' THEN SPLIT(SPLIT(a.dish_info, '-\\(')[1], ',')[0]
                            ELSE NULL
                        END AS dish_code
                        ,CASE
                            WHEN a.dish_info LIKE '%-(%,%)%' THEN REPLACE(SPLIT(SPLIT(a.dish_info, '-\\(')[1], ',')[1], ')', '')
                            ELSE NULL
                        END AS spec_code
                        ,REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') AS order_ds
                        ,CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) AS order_hour
                        ,c.date_attribute
                        ,ROW_NUMBER() OVER (
                            PARTITION BY a.id, a.shop_id, a.material_code
                            ORDER BY a.change_time DESC
                                    ,a.ds DESC
                        ) AS rn
                FROM    argo_2.dwd_jxc_takeout_material_dish_sales_realtime_record_hf a
                LEFT JOIN (
                            SELECT  TO_CHAR(use_date, 'yyyymmdd') AS use_date
                                    ,date_attribute
                            FROM    argo_2.ads_alg_ieos_marketing_calendar_df
                            WHERE   ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
                        ) c
                ON      REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') = c.use_date
                WHERE   SUBSTR(a.ds, 1, 8) >= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -8, 'dd'), 'yyyymmdd')
                AND     SUBSTR(a.ds, 9, 2) = '${last_hour}'
            ) t
    WHERE   rn = 1
)

,unit_base as (
    SELECT 
        material_base_unit_code,material_unit_code ,material_code,unit_denominator ,unit_molecule 
    FROM (
        SELECT 
            material_base_unit_code,material_unit_code ,material_code,unit_denominator ,unit_molecule
            ,ROW_NUMBER() OVER (
                PARTITION BY material_code, material_unit_code
                ORDER BY material_base_unit_code, unit_denominator, unit_molecule
            ) AS rn
        FROM 
            argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) t
    WHERE rn = 1
)

,takeaway_details AS (
    SELECT  id
            ,pos_store_id
            ,store_name
            ,a.material_code
            ,material_name
            ,b.material_base_unit_code
            ,a.change_amount * NVL(b.unit_molecule / b.unit_denominator, 1) AS change_amount
            ,dish_num
            ,dish_info
            ,dish_bom_detail_id
            ,change_time
            ,platform
            ,hs
            ,dish_name
            ,dish_code
            ,spec_code
            ,order_ds
            ,order_hour
            ,date_attribute
    from takeaway_raw a 
    left join unit_base b
    on a.material_unit_code = b.material_unit_code
    and a.material_code = b.material_code
)

,history_material_sales as (
    SELECT 
        pos_store_id,store_name,material_code,material_name,date_attribute,AVG(change_amount) change_amount
    FROM (
        SELECT 
            pos_store_id,store_name,material_code,material_name,order_ds,date_attribute
            ,sum(a.change_amount) change_amount	
        FROM 
        (
            SELECT pos_store_id,store_name,material_code,material_name,change_amount,order_ds, 
                    date_attribute
            FROM 
                takeaway_details  a 
            WHERE  hs<concat('${today}','00')
                AND order_ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                AND order_ds<'${today}'
                AND order_hour>= 8
                AND order_hour< ${hour}
        )a 
        GROUP BY pos_store_id,store_name,material_code,material_name,order_ds,date_attribute
    )t1 
    GROUP BY pos_store_id,store_name,material_code,material_name,date_attribute
)

,today_material_sales as (
    SELECT 
        pos_store_id,store_name
        ,material_code,material_name, max(a.material_base_unit_code) as material_base_unit_code
        ,date_attribute
        ,sum(a.change_amount) AS change_amount, order_ds
    FROM 
    (
        SELECT pos_store_id
        ,store_name
        ,material_code
        ,material_name
        ,change_amount
        ,order_ds
        ,date_attribute
        ,material_base_unit_code
        FROM 
            takeaway_details  a 
        WHERE a.hs>=concat('${today}','08')
            AND order_ds = '${today}'
            AND order_hour >= 8
            AND order_hour < ${hour}
    )a 
    GROUP BY pos_store_id,store_name,material_code,material_name,date_attribute,order_ds
)

--- 历史上当前时点至业务日结束时间的累计外卖单量
,history_after_raw AS (
    SELECT
        id,
        shop_id as pos_store_id,
        material_code,
        material_name,
        material_unit_code,
        change_amount,
        change_time,
        order_ds,
        ds
    FROM (
        SELECT
            id,
            shop_id,
            material_code,
            material_name,
            material_unit_code,
            -1 * change_amount AS change_amount,
            change_time,
            SUBSTR(ds, 1, 8) AS order_ds,
            ds,
            ROW_NUMBER() OVER (PARTITION BY id, shop_id, material_code ORDER BY ds DESC) AS rn
        FROM argo_2.dwd_jxc_takeout_material_dish_history_cumulative_record_hf a
        WHERE SUBSTR(a.ds, 1, 8) < '${today}'
          AND SUBSTR(a.ds, 1, 8) >= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -8, 'dd'),'yyyymmdd')
          AND SUBSTR(a.ds, 9, 2) = '${hour}'
    ) t
    WHERE rn = 1
)

,history_after_details as (
    SELECT 
        a.pos_store_id
        ,material_code
        ,max(a.material_name) as material_name
        ,a.order_ds
        ,c.date_attribute
        ,SUM(a.change_amount) AS change_amount	
        ,max(a.material_unit_code) as material_unit_code
    FROM history_after_raw a 
    LEFT JOIN (
                SELECT  TO_CHAR(use_date, 'yyyymmdd') AS use_date ,date_attribute
                FROM    argo_2.ads_alg_ieos_marketing_calendar_df
                WHERE   ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
            ) c
    ON  a.order_ds = c.use_date
    -- ON    REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') = c.use_date
    GROUP BY a.pos_store_id,a.material_code,a.order_ds,c.date_attribute
)
,history_after_material_sales as (
    SELECT 
        a.pos_store_id
        ,a.material_code
        ,a.material_name
        ,a.order_ds
        ,a.date_attribute
        ,a.change_amount * NVL(b.unit_molecule / b.unit_denominator, 1) AS change_amount
    FROM history_after_details a 
    left join unit_base b
    on a.material_unit_code = b.material_unit_code
    and a.material_code = b.material_code
)

--- 销量偏差分析
,deviation_analysis as (
    SELECT 
        a.pos_store_id 
        ,a.store_name
        ,a.material_code
        ,a.material_name
        ,a.material_base_unit_code
        ,a.order_ds AS adb_date
        ,a.date_attribute
        ,a.change_amount AS today_sales_quantity
        ,COALESCE(b.change_amount, 0) AS history_avg_sales_quantity
        ,CASE WHEN COALESCE(b.change_amount, 0)=0 THEN 999
            ELSE ROUND(a.change_amount / COALESCE(b.change_amount, 0), 4) END AS today_sales_deviation_rate
        ,CASE WHEN COALESCE(b.change_amount, 0)=0 THEN 999
            ELSE ROUND((a.change_amount - COALESCE(b.change_amount, 0)) / COALESCE(b.change_amount, 0), 4) END AS today_sales_growth_rate
        , a.change_amount-COALESCE(b.change_amount, 0) AS today_sales_change

    FROM today_material_sales a 
    LEFT JOIN history_material_sales b 
    ON a.pos_store_id = b.pos_store_id 
    AND a.material_code = b.material_code 
    AND a.date_attribute = b.date_attribute
)

,forecast as (
    SELECT 
        a.pos_store_id,a.store_name
        ,a.material_code,a.material_name
        ,a.material_base_unit_code
        ,a.adb_date
        ,a.date_attribute
        ,a.today_sales_quantity
        ,a.history_avg_sales_quantity
        ,a.today_sales_deviation_rate,a.today_sales_growth_rate,a.today_sales_change
        ,COALESCE(b.after_change_amount,0) as history_avg_sales_quantity_after
        -- case when COALESCE(b.after_change_amount,0)=0 THEN a.today_sales_quantity
        --     ELSE a.today_sales_deviation_rate * COALESCE(b.after_change_amount,0) END as forecast_sales_after_hour_quantity,
        -- ,case when COALESCE(b.after_change_amount,0)=0 THEN a.today_sales_quantity
        --     ELSE a.today_sales_quantity + a.today_sales_deviation_rate * COALESCE(b.after_change_amount,0) END as forecast_today_sales_quantity
        -- ,nvl(a.today_sales_quantity + COALESCE(b.after_change_amount,0) *(today_sales_quantity / history_avg_sales_quantity),today_sales_quantity) AS forecast_today_sales_quantity
        , LEAST(a.today_sales_quantity + COALESCE(b.after_change_amount, 0) 
        * CASE WHEN a.history_avg_sales_quantity = 0 THEN 1 ELSE a.today_sales_quantity / a.history_avg_sales_quantity END,
        a.today_sales_quantity * 3) AS forecast_today_sales_quantity  ---- 防止极端值，今日预测不能超过截止当前售卖的3倍
    FROM 
        deviation_analysis a 
    LEFT JOIN (
        SELECT pos_store_id,material_code,material_name,date_attribute,AVG(change_amount) as after_change_amount
        FROM history_after_material_sales t1 
        GROUP BY pos_store_id,material_code,material_name,date_attribute
    )b 
    ON a.pos_store_id = b.pos_store_id AND a.material_code = b.material_code AND a.date_attribute = b.date_attribute
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df PARTITION(ds='${todayhh}')
SELECT 
    a.pos_store_id
    ,a.store_name
    ,a.material_code
    ,a.material_name
    ,a.material_base_unit_code
    ,a.adb_date
    ,a.date_attribute
    ,a.today_sales_quantity
    ,a.history_avg_sales_quantity
    ,a.history_avg_sales_quantity_after  
    ,a.today_sales_deviation_rate  
    ,a.today_sales_growth_rate
    ,a.today_sales_change
    ,a.forecast_today_sales_quantity

FROM forecast a 
;

