# argo_2.dws_jxc_secondary_replenishment_df

## 来源任务
- `knowledge/code/ads_jxc_secondary_replenishment_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `version` | `STRING` | 版本日期 |
| `shop_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 父品类名称 |
| `parent_category_id` | `STRING` | 父品类ID |
| `category_name` | `STRING` | 品类名称 |
| `category_id` | `STRING` | 品类ID |
| `recent_order_quantity` | `DOUBLE` | 最近订单量 |
| `today_gap` | `DOUBLE` | 今日缺口 |
| `today_sales_quantity` | `DOUBLE` | 今日销售量 |
| `forecast_today_sales_quantity` | `DOUBLE` | 预测销售量 |
| `today_available_stock` | `DOUBLE` | 今日实际库存 |
| `today_sales_ratio` | `DOUBLE` | 销售比例 |
| `today_sales_growth_rate` | `DOUBLE` | 销售增长率 |
| `today_sales_change` | `DOUBLE` | 销售变化量 |
| `tomorrow_gap` | `DOUBLE` | 明日缺口 |
| `forecast_tomorrow_sales_quantity` | `DOUBLE` | 明日预测销售量 |
| `today_trans_inventory` | `DOUBLE` | 今日在途库存 |
| `sellday_gap` | `DOUBLE` | 销售日缺口 |
| `sellday_forecast_qty` | `DOUBLE` | 销售日预测销售量 |
| `today_recommend` | `DOUBLE` | 推荐量 |
| `total_abnormal_gap` | `DOUBLE` | 异常缺口总量 |
| `total_abnormal_gap_detail_json` | `STRING` | 缺口详情JSON |
| `total_gap` | `DOUBLE` | 总缺口 |
| `need_replenish_quantity` | `DOUBLE` | 需补货数量 |
| `material_base_unit_code` | `STRING` | 物料基本单位编码 |
| `recommendunit` | `STRING` | 开货单位 |
| `business_type` | `STRING` | 是否直送 |
| `sell_num_avg_today` | `STRING` | 参考销量 |
| `t_one_refer_order` | `STRING` | 单物料参考订货 |
| `t_set_refer_order` | `STRING` | 物料集参考订货 |
| `material_unit_name` | `STRING` | 开货单位名称 |
| `material_base_unit_name` | `STRING` | 基本单位名称 |
| `afternoon_increase_trans_inventory` | `DOUBLE` | 11点至当前时间新增在途 |
| `afternoon_decrease_trans_inventory` | `DOUBLE` | 11点至当前时间取消在途 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
