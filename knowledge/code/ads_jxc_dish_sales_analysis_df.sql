--@exclude_input=argo_2.dim_jxc_bom_base_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-27 16:42:53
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
base as (
    SELECT 
        a.*,dish_unicode_rate_data
    FROM (
        select *
        from (
            SELECT *,
                ROW_NUMBER() OVER (PARTITION BY pos_store_id,dish_code ORDER BY today_sales_deviation_rate DESC) AS rn
            FROM argo_2.dwd_jxc_dish_sales_deviation_forecast_df
            WHERE ds='${todayhh}'
        )a where rn=1
    )a 
    LEFT JOIN (
        SELECT pos_store_id,dish_code,COLLECT_SET(dish_unicode||':'||today_sales_deviation_rate) AS dish_unicode_rate_data
        FROM argo_2.dwd_jxc_dish_sales_deviation_forecast_df
        WHERE ds='${todayhh}'
        GROUP BY pos_store_id,dish_code
    )b ON a.pos_store_id=b.pos_store_id AND a.dish_code=b.dish_code
)
,dish_sales_deviation_analysis as (
    SELECT 
        '${today}' AS version,
        a.pos_store_id ,
        store_name,
        b.material_code,
        b.material_name,
        a.dish_code,
        a.dish_name,
        main_dish_flag,
        if(today_sales_deviation_rate>1.2,1,0) AS abnormal_flag,
        '-' AS  abnormal_reason,
        today_sales_deviation_rate,
        today_sales_quantity,
        forecast_today_sales_quantity,
        today_avg_table_sales,
        history_avg_table_sales,
        TO_JSON(named_struct(
            '历史同期平均销量', history_avg_sales_quantity,
            '本时段后历史同期平均销量', history_avg_sales_quantity_after
            -- 'dish_unicode偏差率明细', dish_unicode_rate_data
        )) history_dish_sales_analysis_data
    FROM 
        base a 
    LEFT JOIN (
        select pos_store_id,dish_code,material_code,main_dish_flag,material_name
        from argo_2.dim_jxc_bom_base_df
        where ds=MAX_PT('argo_2.dim_jxc_bom_base_df')
    )b on a.pos_store_id=b.pos_store_id and a.dish_code=b.dish_code
    INNER JOIN (
        select shop_id,material_code,material_name
        from argo_2.ads_algo_material_recommend_check_df
        WHERE ds=concat('${today}','11') and wastage='否'
        GROUP BY shop_id,material_code,material_name
    )c on a.pos_store_id=c.shop_id AND b.material_code=c.material_code
    
)


INSERT OVERWRITE TABLE argo_2.ads_jxc_dish_sales_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    version,
    pos_store_id,
    store_name,
    material_code,
    material_name,
    dish_code,
    dish_name,
    main_dish_flag,
    abnormal_flag,
    abnormal_reason,
    today_sales_deviation_rate,
    today_sales_quantity,
    forecast_today_sales_quantity,
    today_avg_table_sales,
    history_avg_table_sales,
    history_dish_sales_analysis_data
FROM 
    dish_sales_deviation_analysis a

;

INSERT OVERWRITE TABLE argo_2_dev.ads_jxc_dish_sales_analysis_df PARTITION (ds='${todayhh}')
SELECT 
    version,pos_store_id,store_name,material_code,material_name,dish_code,
    dish_name,main_dish_flag,abnormal_flag,abnormal_reason,
    today_sales_deviation_rate,
    today_sales_quantity,
    forecast_today_sales_quantity,
    today_avg_table_sales,history_avg_table_sales,
    history_dish_sales_analysis_data
FROM argo_2.ads_jxc_dish_sales_analysis_df
WHERE ds='${todayhh}'


-- DROP TABLE argo_2_dev.ads_jxc_dish_sales_analysis_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_jxc_dish_sales_analysis_df (
--     version                    STRING COMMENT '版本号',
--     pos_store_id               STRING COMMENT '门店ID',
--     store_name                 STRING COMMENT '门店名称',
--     material_code              STRING COMMENT '物料编码',
--     material_name              STRING COMMENT '物料名称',
--     dish_code                  STRING COMMENT '菜品编码',
--     dish_name                  STRING COMMENT '菜品名称',
--     main_dish_flag             STRING COMMENT '主菜标识',
--     abnormal_flag              STRING COMMENT '异常标识',
--     abnormal_reason            STRING COMMENT '异常原因',
--     today_sales_deviation_rate       STRING COMMENT '销售偏差率',
--     today_sales_quantity       STRING COMMENT '今日实时销量',
--     forecast_today_sales_quantity      STRING COMMENT '今日预测销量',
--     today_avg_table_sales      STRING COMMENT '今日桌均销量',
--     history_avg_table_sales    STRING COMMENT '历史桌均销量',
--     history_dish_sales_analysis_data STRING COMMENT '销量分析数据'
-- )
-- COMMENT '进销存-菜品销量偏差分析表（对比今日销售与历史同期水平，识别异常波动）'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')




