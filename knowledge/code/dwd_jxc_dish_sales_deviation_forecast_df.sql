--@exclude_input=argo_2.src_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--odps sql 
--********************************************************************--
--创建时间:2026-02-02 11:21:04
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
dish_list_detail_hi as (
    SELECT 
        a.*,b.dish_code,b.dish_unicode,c.date_attribute,b.store_name
    FROM (
        SELECT a.id,a.shop_id,a.dish_name,a.unit,a.dish_standard_id,a.quantity
            ,from_unixtime(CAST(a.order_time / 1000 AS BIGINT))	AS order_time_ex
            ,HOUR(from_unixtime(CAST(a.order_time / 1000 AS BIGINT))) AS order_hour
            ,TO_CHAR(from_unixtime(CAST(a.order_time / 1000 AS BIGINT)),'yyyymmdd') AS order_ds
            ,CASE 
                WHEN dish_type IN (1, 3) THEN concat(trim(dish_standard_id), '-', trim(dish_id), '-', trim(shop_id))
                WHEN dish_type = 4 THEN concat(trim(dish_id), '-', trim(shop_id))
                ELSE ''
            END AS stand_id,table_bill_id,min(hs) AS hs
            --,max(b.store_name) AS store_name
        FROM 
            udi.src_jxc_pos_pro_dish_list_detail_hi  a 
        INNER JOIN (
            SELECT a.pos_store_id,a.store_name
            FROM argo_2.ads_algo_gyl_base_organization_day_df a 
            INNER JOIN argo_2.src_argo_mid_store_df b ON a.store_name = b.store_name
            where a.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
                and b.ds = MAX_PT('argo_2.src_argo_mid_store_df')
        )b ON a.shop_id = b.pos_store_id
        WHERE a.hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd'),'08')
        GROUP BY a.id,a.shop_id,a.dish_name,a.unit,a.dish_standard_id,a.quantity,a.order_time,a.dish_type,a.table_bill_id,a.dish_id
    )a
    INNER JOIN(
        SELECT mdm_dish_id 
                ,store_name
                ,dish_name 
                ,dish_code
                ,dish_unicode
                ,standard_name
                ,standard_id
        FROM cmdm.dim_itm_dish
        WHERE ds=MAX_PT('cmdm.dim_itm_dish') and dish_unicode is not null
    )b ON a.stand_id = b.mdm_dish_id 
    LEFT JOIN ( 
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    )c ON a.order_ds = c.use_date
)
,history_sales as (
    SELECT 
        shop_id,dish_code,dish_unicode,date_attribute,AVG(sale_quantity) sale_quantity,AVG(table_cnt) table_cnt
    FROM (
        SELECT 
            a.shop_id,dish_code,dish_unicode,order_ds,date_attribute
            ,sum(a.quantity) sale_quantity	
            ,COUNT(distinct table_bill_id) table_cnt
        FROM 
        (
            SELECT a.shop_id,dish_code,dish_unicode,a.quantity,order_ds,table_bill_id,date_attribute
            FROM 
                dish_list_detail_hi  a 
            WHERE hs<concat('${today}','00')
                    AND order_ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                    AND order_ds<'${today}'
                    AND order_hour>= 8
                    AND order_hour< '${hour}'
        )a 
        GROUP BY a.shop_id,dish_code,dish_unicode,order_ds,date_attribute
    )t1 
    GROUP BY shop_id,dish_code,dish_unicode,date_attribute
)

,today_sales as (
    SELECT 
        a.shop_id,store_name,dish_unicode,date_attribute,a.order_ds,max(a.dish_name) dish_name,max(dish_code) dish_code
        ,sum(a.quantity) AS sale_quantity	
        ,COUNT(distinct table_bill_id) table_cnt
    FROM 
    (
        SELECT a.shop_id,store_name,dish_code,dish_name,dish_unicode,a.quantity,order_ds,table_bill_id,date_attribute
        FROM 
            dish_list_detail_hi  a 
        WHERE a.hs>=concat('${today}','08')
            AND order_ds = '${today}'
            AND order_hour >= 8
            AND order_hour < '${hour}'
    )a 
    GROUP BY a.shop_id,store_name,dish_unicode,date_attribute,a.order_ds
)

,deviation_analysis as (
    SELECT 
        a.shop_id 
        ,a.store_name
        ,a.dish_code
        ,a.dish_unicode
        ,a.dish_name
        ,a.order_ds AS adb_date
        ,a.date_attribute AS date_attribute
        ,a.sale_quantity AS today_sales_quantity
        ,COALESCE(b.sale_quantity, 0) AS history_avg_sales_quantity
        ,CASE WHEN COALESCE(b.sale_quantity, 0)=0 THEN 999
            ELSE ROUND(a.sale_quantity / COALESCE(b.sale_quantity, 0), 4) END AS today_sales_deviation_rate
        ,CASE WHEN COALESCE(b.sale_quantity, 0)=0 THEN 999
            ELSE ROUND((a.sale_quantity - COALESCE(b.sale_quantity, 0)) / COALESCE(b.sale_quantity, 0), 4) END AS today_sales_growth_rate
        ,a.table_cnt AS today_table_cnt
        ,b.table_cnt AS history_avg_table_cnt
    FROM today_sales a 
    LEFT JOIN history_sales b ON a.shop_id = b.shop_id AND a.dish_unicode = b.dish_unicode AND a.date_attribute = b.date_attribute
)

,forecast as (
    SELECT 
        a.shop_id,a.store_name,a.dish_code,a.dish_unicode,a.dish_name,a.adb_date,a.date_attribute,
        a.today_sales_quantity,a.history_avg_sales_quantity,a.today_sales_deviation_rate,a.today_sales_growth_rate,
        COALESCE(b.sale_quantity,0) as history_avg_sales_quantity_after,
        case when COALESCE(b.sale_quantity,0)=0 THEN a.today_sales_quantity
            ELSE a.today_sales_deviation_rate * COALESCE(b.sale_quantity,0) END as forecast_sales_after_hour_quantity,
        case when COALESCE(b.sale_quantity,0)=0 THEN a.today_sales_quantity
            ELSE a.today_sales_quantity + a.today_sales_deviation_rate * COALESCE(b.sale_quantity,0) END as forecast_today_sales_quantity,
        a.today_table_cnt,a.history_avg_table_cnt
    FROM 
        deviation_analysis a 
    LEFT JOIN (
        SELECT 
            shop_id,dish_code,dish_unicode,date_attribute,AVG(sale_quantity) sale_quantity
        FROM (
            SELECT 
                a.shop_id,dish_code,dish_unicode,order_ds,date_attribute
                ,SUM(quantity) AS sale_quantity	
                ,COUNT(distinct table_bill_id) table_cnt
            FROM 
            (
                SELECT a.shop_id,dish_code,dish_unicode,a.quantity,order_ds,table_bill_id,date_attribute
                FROM 
                    dish_list_detail_hi  a 
                WHERE hs<concat('${today}','00')
                        AND order_ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
                        AND order_ds<'${today}'
                        AND (order_hour>= '${hour}' OR  order_hour< '8')
            )a 
            GROUP BY a.shop_id,dish_code,dish_unicode,order_ds,date_attribute
        )t1 
        GROUP BY shop_id,dish_code,dish_unicode,date_attribute
    )b ON a.shop_id = b.shop_id AND a.dish_unicode = b.dish_unicode AND a.date_attribute = b.date_attribute
)
,table_sales AS (
    SELECT history_avg_table_qty,today_table_qty,pos_store_id,forecast_today_table_qty
    FROM argo_2.dwd_jxc_table_sales_deviation_analysis_df
    WHERE ds='${todayhh}'
)

-- x["parent_category_name"] in ('杂货','手作饮品类','员工餐','其他') and x['if_clutter'] == 1:

INSERT OVERWRITE TABLE argo_2.dwd_jxc_dish_sales_deviation_forecast_df PARTITION(ds='${todayhh}')
SELECT 
    shop_id
    ,store_name
    ,dish_code
    ,dish_unicode
    ,dish_name
    ,adb_date
    ,date_attribute
    ,today_sales_quantity
    ,history_avg_sales_quantity
    -- ,forecast_today_table_qty
    -- ,history_avg_table_qty
    ,today_sales_deviation_rate
    ,today_sales_growth_rate
    ,history_avg_sales_quantity_after
    ,forecast_sales_after_hour_quantity
    ,CASE WHEN history_avg_sales_quantity>0 THEN forecast_today_sales_quantity
    ELSE today_sales_quantity*forecast_today_table_qty/today_table_qty END forecast_today_sales_quantity
    ,today_sales_quantity / today_table_qty AS today_avg_table_sales
    ,history_avg_sales_quantity / history_avg_table_qty AS history_avg_table_sales
FROM forecast a 
LEFT JOIN table_sales b ON a.shop_id = b.pos_store_id

;

-- -- -- 创建销量偏差率表
-- DROP TABLE argo_2_dev.dwd_jxc_dish_sales_deviation_forecast_df;
-- -- 创建菜品销量偏差分析表
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_dish_sales_deviation_forecast_df (
--     pos_store_id               STRING COMMENT '门店ID',
--     store_name                 STRING COMMENT '门店名称',
--     dish_code                  STRING COMMENT '菜品编码dish_code',
--     dish_unicode                  STRING COMMENT '菜品编码',
--     dish_name                  STRING COMMENT '菜品名称',
--     adb_date                   STRING COMMENT '业务日期',
--     date_attribute             STRING COMMENT '日期属性（高峰/低峰）',
--     today_sales_quantity       STRING COMMENT '今日销售数量',
--     history_avg_sales_quantity STRING COMMENT '历史同期平均销售数量',
--     today_sales_deviation_rate       STRING COMMENT '销售偏差率（今日/历史平均）',
--     today_sales_growth_rate          STRING COMMENT '销售增长率（(今日-历史)/历史）',
--     history_avg_sales_quantity_after STRING COMMENT '本时段后历史同期平均销售数量',
--     forecast_sales_after_hour_quantity STRING COMMENT '本时段后预测销售数量',
--     forecast_today_sales_quantity    STRING COMMENT '预测销售数量',
--     today_avg_table_sales      STRING COMMENT '今日桌均销量',
--     history_avg_table_sales    STRING COMMENT '历史桌均销量'
-- )
-- COMMENT '进销存-菜品销量偏差分析表（对比今日销售与历史同期水平，识别异常波动）'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')

