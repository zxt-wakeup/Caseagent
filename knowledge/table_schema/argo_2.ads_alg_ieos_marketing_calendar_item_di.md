# argo_2.ads_alg_ieos_marketing_calendar_item_di

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `use_date` | `DATE` | 使用日期 |
| `pos_store_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名称 |
| `city_code` | `STRING` | 城市code |
| `city_name` | `STRING` | 城市名称 |
| `city_level` | `STRING` | 城市级别 |
| `dept` | `STRING` | 大区经理 |
| `area` | `STRING` | 区域 |
| `yc_brand_name` | `STRING` | 品牌名称 |
| `yc_brand_code` | `STRING` | 品牌code |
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
