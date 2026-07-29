# argo_2.dwd_dish_hour_forecast_monitor_df

## 来源任务
- `knowledge/code/de_feishu_dish_hour_forecast_monitor_df.py`
- `knowledge/code/dwd_dish_hour_forecast_monitor_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `city_name` | `STRING` | 城市名称 |
| `pos_store_id` | `STRING` | 门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `busi_date` | `STRING` | 业务日期 |
| `forecast_date` | `STRING` | 预测日期 |
| `date_type` | `INT` | 日期类型 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_name` | `STRING` | 规格名称 |
| `standard_code` | `STRING` | 规格编码 |
| `hh` | `INT` | 小时 |
| `hh_str` | `STRING` | 小时字符串显示，如09点-10点 |
| `hour_sale_cnt` | `BIGINT` | 小时销售数量 |
| `hour_real_qty` | `BIGINT` | 小时实际销售数量 |
| `day_sale_cnt` | `BIGINT` | 日销售数量 |
| `day_real_qty` | `BIGINT` | 日实际销售数量 |
| `hour_sale_ratio` | `DOUBLE` | 小时销售占比 |
| `dish_type_parent_code` | `STRING` | 父类菜品类型编码 |
| `dish_type_parent_name` | `STRING` | 父类菜品类型名称 |
| `dish_type_children_code` | `STRING` | 子类菜品类型编码 |
| `dish_type_children_name` | `STRING` | 子类菜品类型名称 |
| `hour_forecast_qty_raw` | `DOUBLE` | 小时预测数量（原始） |
| `history_hour_sale_cnt` | `BIGINT` | 历史小时销售数量 |
| `history_day_sale_cnt` | `BIGINT` | 历史日销售数量 |
| `ratio_source` | `STRING` | 占比来源 |
| `category_name` | `STRING` | 菜品分类名称 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
