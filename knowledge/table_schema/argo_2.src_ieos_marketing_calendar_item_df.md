# argo_2.src_ieos_marketing_calendar_item_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/src_ieos_marketing_calendar_item_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `use_date` | `DATE` | 使用日期 |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `city_code` | `STRING` | 城市code |
| `city_name` | `STRING` | 城市名称 |
| `city_level` | `STRING` | 城市级别 |
| `dept` | `STRING` | 大区 |
| `area` | `STRING` | 大仓 |
| `low_tables` | `INT` | 低峰桌数(算法推送) |
| `high_tables` | `INT` | 高峰桌数(算法推送) |
| `calculate_tables` | `INT` | 预测桌数(算法推送) |
| `category_id` | `STRING` | 分类id |
| `category_name` | `STRING` | 分类名称 |
| `festival_holiday_num` | `DOUBLE` | 节假日系数(算法推送) |
| `operation_num` | `DOUBLE` | 运营系数 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_name` | `STRING` | 创建人 |
| `update_time` | `DATETIME` | 更新时间 |
| `update_name` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
