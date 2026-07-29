# argo_2.dwd_small_forecast_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 日期 |
| `pos_store_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `income_tax` | `STRING` | 桌数/千元预测量 |
| `one_table_use` | `STRING` | 单桌/千元使用量 |
| `table_use` | `STRING` | 未来预测使用量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
