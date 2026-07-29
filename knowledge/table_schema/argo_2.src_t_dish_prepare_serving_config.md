# argo_2.src_t_dish_prepare_serving_config

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_tran_dish_suggest_df.sql`
- `knowledge/code/src_t_dish_prepare_serving_config.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增主键 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称快照 |
| `serving_standard_seconds` | `DECIMAL(38,18)` | 上菜标准工时，单位秒，支持两位小数 |
| `last_import_batch_no` | `STRING` | 最近一次导入批次号 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `create_by` | `STRING` | 创建人 |
| `update_by` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
