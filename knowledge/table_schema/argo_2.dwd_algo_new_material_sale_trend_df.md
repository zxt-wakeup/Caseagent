# argo_2.dwd_algo_new_material_sale_trend_df

## 来源任务
- `knowledge/code/dwd_algo_new_material_sale_trend_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `is_type` | `STRING` | 新品标识 |
| `sale_quantity` | `DOUBLE` | 昨日销量 |
| `rate` | `DOUBLE` | 上涨趋势 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
