# argo_2.ads_alg_table_hour_df

## 来源任务
- `knowledge/code/ads_alg_table_hour_df.sql`
- `knowledge/code/dwd_dish_hour_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | POS门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `open_time` | `STRING` | 时段 |
| `date_type_1` | `DOUBLE` | 占比情况(今日工作日明日工作日) |
| `date_type_2` | `DOUBLE` | 占比情况(今日工作日明日节假日) |
| `date_type_3` | `DOUBLE` | 占比情况(今日节假日明日工作日) |
| `date_type_4` | `DOUBLE` | 占比情况(今日节假日明日节假日) |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
