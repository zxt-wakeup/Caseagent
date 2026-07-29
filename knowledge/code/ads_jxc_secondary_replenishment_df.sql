--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=alg_prd.ads_open_material_off_di
--odps sql 
--********************************************************************--
--创建时间:2026-01-28 14:40:12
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
material_off as (
    SELECT
        b.pos_store_id,
        a.material_code,
        TO_JSON(named_struct(
            '下架时间',min(last_modify_time),
            '替换物料', COLLECT_SET(re_material_code||':'||re_material_name)
        )) material_off_data
    FROM alg_prd.ads_open_material_off_di a
    LEFT JOIN (
        SELECT  store_code,pos_store_id
        FROM    argo_2.ads_algo_gyl_base_organization_day_df
        WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') 
        UNION 
        SELECT  store_old_code as store_code,pos_store_id
        FROM    argo_2.ads_algo_gyl_base_organization_day_df
        WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') 
    )b ON a.store_code=b.store_code
    WHERE a.ds = concat('${today}','08')
    GROUP BY b.pos_store_id,a.material_code
)

INSERT OVERWRITE TABLE argo_2.ads_jxc_secondary_replenishment_df PARTITION (ds='${todayhh}')
SELECT 
    version,
    a.shop_id,
    store_name,
    a.material_code,
    material_name,
    parent_category_name,
    parent_category_id,
    category_name,
    category_id,
    today_sales_quantity,       --今日实时销量
    today_available_stock,            --今日实际库存
    today_sales_ratio,                --今日销量偏差率
    today_sales_growth_rate,          --今日销量增长率       
    today_sales_change,     --今日销量涨跌（绝对值）
    forecast_today_sales_quantity, --今日预测销量
    today_gap,                  --今日缺口
    tomorrow_gap,               --明日缺口
    forecast_tomorrow_sales_quantity,      --明日销量预测
    today_trans_inventory,      --今日在途库存
    sellday_gap,                --销售日缺口
    sellday_forecast_qty,       --销售日预测
    today_recommend,                  --推荐量
    total_abnormal_gap,         --异常情况产生量
    total_abnormal_gap_detail_json,            --异常情况分布
    total_gap,                  --总缺口量
    need_replenish_quantity,    --需补货量
    material_base_unit_code,    --物料基本单位编码
    recommendunit,              --开货单位
    CASE WHEN today_sales_deviation_rate>1.2 THEN '菜品销量异常'
        WHEN total_gap>0 and total_abnormal_gap>0 THEN '异常扣减' 
        WHEN total_gap>0 THEN '其他异常'
        ELSE '正常' END AS abnormal_type,     --异常类型
    dish_detail as abnormal_detail,
    c.material_off_data,         --下架物料
    a.business_type, --是否直送
    a.sell_num_avg_today,a.t_one_refer_order,a.t_set_refer_order,a.recent_order_quantity,
    a.material_unit_name,
    a.material_base_unit_name,
    a.afternoon_increase_trans_inventory,
    a.afternoon_decrease_trans_inventory
FROM argo_2.dws_jxc_secondary_replenishment_df a
LEFT JOIN (
    SELECT pos_store_id,material_code,max(today_sales_deviation_rate) as today_sales_deviation_rate,
        CONCAT_WS(',',COLLECT_SET(dish_code||':'||dish_name||':'||today_sales_deviation_rate||':'||history_dish_sales_analysis_data)) as dish_detail 
    FROM argo_2.ads_jxc_dish_sales_analysis_df
    WHERE ds='${todayhh}'
    GROUP BY pos_store_id,material_code
) b ON a.shop_id=b.pos_store_id and a.material_code=b.material_code
LEFT JOIN material_off c ON a.shop_id=c.pos_store_id and a.material_code=c.material_code
WHERE ds = '${todayhh}' and (today_sales_deviation_rate>1.2 OR total_gap>0)
;

INSERT OVERWRITE TABLE argo_2_dev.ads_jxc_secondary_replenishment_df PARTITION (ds='${todayhh}')
SELECT 
    version,shop_id,store_name,material_code,material_name,parent_category_name,parent_category_id,
    category_name,category_id,today_sales_quantity,today_available_stock,
    today_sales_ratio,today_sales_growth_rate,today_sales_change,forecast_today_sales_quantity,
    today_gap,tomorrow_gap,forecast_tomorrow_sales_quantity,today_trans_inventory,sellday_gap,sellday_forecast_qty,
    today_recommend,total_abnormal_gap,total_abnormal_gap_detail_json,
    total_gap,need_replenish_quantity,material_base_unit_code,recommendunit,abnormal_type,abnormal_detail,
    material_off_data,business_type,sell_num_avg_today,t_one_refer_order,t_set_refer_order,
    recent_order_quantity,order_unit_name,base_unit_name, 
    afternoon_increase_trans_inventory, afternoon_decrease_trans_inventory
FROM argo_2.ads_jxc_secondary_replenishment_df
WHERE ds='${todayhh}'


-- -- 创建结果表
-- DROP TABLE ads_jxc_secondary_replenishment_df;
-- CREATE TABLE IF NOT EXISTS ads_jxc_secondary_replenishment_df (
--     version STRING COMMENT '版本',
--     shop_id STRING COMMENT '门店ID',
--     store_name STRING COMMENT '门店名称',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     parent_category_name STRING COMMENT '父级品类名称',
--     parent_category_id STRING COMMENT '父级品类ID',
--     category_name STRING COMMENT '品类名称',
--     category_id STRING COMMENT '品类ID',
--     today_sales_quantity DOUBLE COMMENT '今日实时销量',
--     today_available_stock DOUBLE COMMENT '今日实际库存',
--     today_sales_ratio DOUBLE COMMENT '今日销量偏差率',
--     today_sales_growth_rate DOUBLE COMMENT '今日销量增长率',
--     today_sales_change DOUBLE COMMENT '今日销量涨跌（绝对值）',
--     forecast_today_sales_quantity DOUBLE COMMENT '今日预测销量',
--     today_gap DOUBLE COMMENT '今日缺口',
--     tomorrow_gap DOUBLE COMMENT '明日缺口',
--     forecast_tomorrow_sales_quantity DOUBLE COMMENT '明日销量预测',
--     today_trans_inventory DOUBLE COMMENT '今日在途库存',
--     sellday_gap DOUBLE COMMENT '销售日缺口',
--     sellday_forecast_qty DOUBLE COMMENT '销售日预测',
--     today_recommend DOUBLE COMMENT '推荐量',
--     total_abnormal_gap DOUBLE COMMENT '异常情况产生量',
--     total_abnormal_gap_detail_json STRING COMMENT '异常情况分布',
--     total_gap DOUBLE COMMENT '总缺口量',
--     need_replenish_quantity DOUBLE COMMENT '需补货量',
--     material_base_unit_code STRING COMMENT '物料基本单位编码',
--     recommendunit STRING COMMENT '开货单位',
--     abnormal_type STRING COMMENT '异常类型',
--     abnormal_detail STRING COMMENT '异常详情',
--     material_off_data STRING COMMENT '物料下架',
--     business_type STRING COMMENT '是否直送'
-- )
-- COMMENT '二次补货物料缺口汇总表'
-- PARTITIONED BY (ds STRING COMMENT '分区日期')
