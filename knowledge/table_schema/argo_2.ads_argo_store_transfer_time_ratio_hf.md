# argo_2.ads_argo_store_transfer_time_ratio_hf

## 来源任务
- `knowledge/code/ads_argo_store_transfer_time_ratio_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店编码 |
| `forecast_qty` | `STRING` | 桌数预测 |
| `busi_table_nums_qt` | `STRING` | 当日已售桌数 |
| `time_ratio` | `STRING` | 时间系数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
