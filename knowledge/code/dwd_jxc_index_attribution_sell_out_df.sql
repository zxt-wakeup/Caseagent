--odps sql 
--********************************************************************--
--创建时间:2026-05-19 11:06:18
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：门店物料库存归因明细
--加工逻辑：参数：${bizdate} 业务日 yyyymmdd；${bizdatehh} 库存快照分区（通常为当日小时，如 yyyymmddhh）
-- 前置任务：指标归因/dwd_jxc_order_base.sql（每日产出 argo_2_dev.dwd_jxc_order_store_material_price_df）
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_index_attribution_sell_out_df (
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     sku_code STRING COMMENT 'SKU编码',
--     material_group_id STRING COMMENT '替换物料集',
--     replace_material_names STRING COMMENT '替换物料名称集合',
--     replace_materials STRING COMMENT '替换物料编码集合',
--     parent_category_name STRING COMMENT '一级名称',
--     category_name STRING COMMENT '二级名称',
--     wastage_material_flag BIGINT COMMENT '消耗品标识',
--     storage_mode_label STRING COMMENT '温层',
--     material_base_unit_name STRING COMMENT '物料基础单位名称',
--     material_unit_name STRING COMMENT '单位名称',
--     area STRING COMMENT '大仓',
--     customer_code STRING COMMENT '客户编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     bp_days BIGINT COMMENT '订货周期',
--     leading_time BIGINT COMMENT '到货周期',
--     sales_amount DOUBLE COMMENT '销售出库数量',
--     sales_money DOUBLE COMMENT '销售出库金额',
--     begin_available_stock DOUBLE COMMENT '期初可用库存',
--     begin_available_stock_money DOUBLE COMMENT '期初可用库存金额',
--     receive_amount DOUBLE COMMENT '到货数量',
--     receive_money DOUBLE COMMENT '到货金额',
--     return_amount DOUBLE COMMENT '退货数量',
--     return_money DOUBLE COMMENT '退货金额',
--     sellout_numerator BIGINT COMMENT '缺货分子',
--     sellout_denominator BIGINT COMMENT '缺货分母',
--     sellout_rate BIGINT COMMENT '缺货率',
--     sellout_dish STRING COMMENT '缺货菜品',
--     sellout_hours STRING COMMENT '缺货小时',
--     replace_sellout_numerator BIGINT COMMENT '替换物料缺货分子',
--     replace_sellout_denominator BIGINT COMMENT '替换物料缺货分母',
--     replace_sellout_rate BIGINT COMMENT '替换物料缺货率',
--     turnover STRING COMMENT '周转天数',
--     actual_delivery_qty DOUBLE COMMENT '实际到货数量',
--     plan_delivery_qty DOUBLE COMMENT '计划到货数量',
--     cover_numerator BIGINT COMMENT '物料覆盖分子',
--     cover_denominator BIGINT COMMENT '物料覆盖分母',
--     cover_rate BIGINT COMMENT '物料覆盖率',
--     algo_acceptance_numerator BIGINT COMMENT '推荐开货采纳分子',
--     algo_acceptance_denominator BIGINT COMMENT '推荐开货采纳分母',
--     algo_acceptance_rate BIGINT COMMENT '推荐开货采纳率',
--     automation_numerator BIGINT COMMENT '自动化率分子',
--     automation_denominator BIGINT COMMENT '自动化率分母',
--     automation_rate BIGINT COMMENT '自动化率',
--     forecast_t1 DOUBLE COMMENT 'T-1预测量',
--     t1_forecast_bias DOUBLE COMMENT 'T-1预测偏差',
--     forecast_t2 DOUBLE COMMENT 'T-2预测量',
--     t2_forecast_bias DOUBLE COMMENT 'T-2预测偏差',
--     order_date_recommend_base_unit DOUBLE COMMENT 'T-2算法开货量-基础单位',
--     order_date_recommend_unit DOUBLE COMMENT 'T-2算法开货量-订货单位',
--     order_date_real_order_base_unit DOUBLE COMMENT 'T-2实际开货量-基础单位',
--     order_date_real_order_unit DOUBLE COMMENT 'T-2实际开货量-订货单位',
--     last_order_date STRING COMMENT '上次订货日期',
--     adjust_price DOUBLE COMMENT '订货成本价-订货单位',
--     unit_price DOUBLE COMMENT '订货成本价-基础单位',
--     material_unit_molecule DOUBLE COMMENT '单位换算分子',
--     material_unit_denominator DOUBLE COMMENT '单位换算分母'
-- )
-- COMMENT '门店物料沽清归因基础数据底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );


INSERT overwrite TABLE argo_2_dev.dwd_jxc_index_attribution_sell_out_df partition(ds='${bizdate}')
SELECT  material_code
        ,material_name
        ,sku_code
        ,material_group_id
        ,replace_material_names
        ,replace_materials

        ,parent_category_name
        ,category_name
        ,wastage_material_flag
        ,storage_mode_label
        
        ,material_base_unit_name
        ,material_unit_name

        ,area
        ,customer_code
        ,pos_store_id
        ,store_code
        ,store_name
        ,bp_days
        ,leading_time

        ,sales_amount
        ,sales_money

        ,begin_available_stock
        ,begin_available_stock_money
        ,receive_amount
        ,receive_money
        ,return_amount
        ,return_money

        ,sellout_numerator
        ,1 AS sellout_denominator
        ,sellout_numerator as sellout_rate
        ,sellout_dish
        ,sellout_hours
        ,replace_sellout_numerator
        ,1 AS replace_sellout_denominator
        ,replace_sellout_numerator as replace_sellout_rate

        ,turnover

        ,actual_delivery_qty
        ,plan_delivery_qty

        ,cover_numerator
        ,1 AS cover_denominator
        ,cover_rate
        
        ,algo_acceptance_numerator
        ,1 AS algo_acceptance_denominator
        ,algo_acceptance_rate

        ,automation_numerator
        ,1 AS automation_denominator
        ,automation_rate

        ,forecast_t1
        ,t1_forecast_bias
        ,forecast_t2
        ,t2_forecast_bias

        ,order_date_recommend_base_unit
        ,order_date_recommend_unit
        ,order_date_real_order_base_unit
        ,order_date_real_order_unit

        ,last_order_date
        ,adjust_price
        ,unit_price
        ,material_unit_molecule
        ,material_unit_denominator

from argo_2_dev.dwd_jxc_store_material_data_base_df
where ds='${bizdate}'


