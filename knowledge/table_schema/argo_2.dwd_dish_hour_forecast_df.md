# argo_2.dwd_dish_hour_forecast_df

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_num_df.sql`
- `knowledge/code/ads_argo_prepare_dish_hour_df.sql`
- `knowledge/code/de_feishu_dish_hour_forecast_monitor_df.py`
- `knowledge/code/dwd_dish_hour_forecast_df.sql`
- `knowledge/code/dwd_dish_hour_forecast_monitor_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | POS系统门店ID，门店唯一标识 |
| `store_code` | `STRING` | 门店编码 |
| `busi_date` | `STRING` | 营业日期 |
| `forecast_date` | `STRING` | 预测生成日期 |
| `date_type` | `INT` | 日期类型，如工作日、周末、节假日 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `hh` | `INT` | 小时，取值范围通常为0-23 |
| `hour_sale_cnt` | `BIGINT` | 小时预测销量 |
| `day_sale_cnt` | `BIGINT` | 全天预测销量 |
| `hour_sale_ratio` | `DOUBLE` | 小时销量占全天销量比例 |
| `dish_type_parent_code` | `STRING` | 菜品一级分类编码 |
| `dish_type_parent_name` | `STRING` | 菜品一级分类名称 |
| `dish_type_children_code` | `STRING` | 菜品二级分类编码 |
| `dish_type_children_name` | `STRING` | 菜品二级分类名称 |
| `hour_forecast_qty_raw` | `DOUBLE` | 小时预测销量原始小数值 |
| `history_hour_sale_cnt` | `BIGINT` | 历史小时销量 |
| `history_day_sale_cnt` | `BIGINT` | 历史全天销量 |
| `ratio_source` | `STRING` | 小时占比来源，dish_ratio菜品占比，table_ratio桌数占比 |
| `category_name` | `STRING` | 后台类别 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
