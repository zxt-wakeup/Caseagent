--odps sql 
--********************************************************************--
--创建时间:2026-02-04 19:35:03
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT
  version AS `数据版本日期`,
  pos_store_id AS `门店ID`,
  store_name AS `门店名称`,
  today_table_qty AS `当日桌数`,
  forecast_today_table_qty AS `当日预测桌数`,
  today_sales_deviation_rate AS `销售偏差率（今日/历史平均）`,
  history_table_analysis_data AS `历史桌台分析数据`,
  ds AS `业务日期分区`
FROM argo_2.ads_jxc_table_sales_analysis_df
WHERE ds = '${todayhh}'

;
SELECT
  version AS `版本号`,
  pos_store_id AS `门店ID`,
  store_name AS `门店名称`,
  material_code AS `物料编码`,
  material_name AS `物料名称`,
  dish_code AS `菜品编码`,
  dish_name AS `菜品名称`,
  main_dish_flag AS `主菜标识`,
  abnormal_flag AS `异常标识`,
  abnormal_reason AS `异常原因`,
  today_sales_deviation_rate AS `销售偏差率`,
  today_sales_quantity AS `今日实时销量`,
  forecast_today_sales_quantity AS `今日预测销量`,
  today_avg_table_sales AS `今日桌均销量`,
  history_avg_table_sales AS `历史桌均销量`,
  history_dish_sales_analysis_data AS `销量分析数据`,
  ds AS `日期分区`
FROM argo_2.ads_jxc_dish_sales_analysis_df
WHERE ds = '${todayhh}'
;



SELECT
  version AS 版本,
  shop_id AS 门店ID,
  store_name AS 门店名称,
  material_code AS 物料编码,
  material_name AS 物料名称,
  parent_category_name AS 父级品类名称,
  parent_category_id AS 父级品类ID,
  category_name AS 品类名称,
  category_id AS 品类ID,
  today_sales_quantity AS 今日实时销量,
  today_available_stock AS 今日实际库存,
  today_sales_ratio AS 今日销量偏差率,
  today_sales_growth_rate AS 今日销量增长率,
  today_sales_change AS 今日销量涨跌,
  forecast_today_sales_quantity AS 今日预测销量,
  today_gap AS 今日缺口,
  tomorrow_gap AS 明日缺口,
  forecast_tomorrow_sales_quantity AS 明日销量预测,
  today_trans_inventory AS 今日在途库存,
  sellday_gap AS 销售日缺口,
  sellday_forecast_qty AS 销售日预测,
  today_recommend AS 推荐量,
  total_abnormal_gap AS 异常情况产生量,
  total_abnormal_gap_detail_json AS 异常情况分布,
  total_gap AS 总缺口量,
  need_replenish_quantity AS 需补货量,
  material_base_unit_code AS 物料基本单位编码,
  recommendunit AS 开货单位,
  abnormal_type AS 异常类型,
  abnormal_detail AS 异常详情,
  material_off_data AS 物料下架,
  business_type AS 是否直送,
  sell_num_avg_today AS 参考销量,
  t_one_refer_order AS 单物料参考订货,
  t_set_refer_order AS 物料集参考订货,
  recent_order_quantity AS 最近订货量,
  order_unit_name AS 开货单位名称,
  base_unit_name AS 基本单位名称,
  ds AS 分区日期
FROM argo_2.ads_jxc_secondary_replenishment_df
WHERE ds = '${todayhh}'