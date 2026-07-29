# argo_2.ads_argo_tran_dish_suggest_df

## 来源任务
- `knowledge/code/ads_argo_position_schedule_suggest_df.sql`
- `knowledge/code/ads_argo_tran_dish_suggest_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | POS系统门店ID，门店唯一标识 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `hh` | `INT` | 小时，取值范围通常为0-23 |
| `sum_dish_sales_hh` | `DOUBLE` | 菜品小时预测销量 |
| `tran_num` | `DOUBLE` | 小时上菜托盘数 |
| `serving_standard_seconds` | `DOUBLE` | 上菜标准工时 |
| `total_hours` | `DOUBLE` | 小时上菜原始预测工时 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
