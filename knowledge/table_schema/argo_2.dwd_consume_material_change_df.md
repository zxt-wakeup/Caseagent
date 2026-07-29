# argo_2.dwd_consume_material_change_df

## 来源任务
- `knowledge/code/ads_check_strategy_log_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_small_start_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `busi_type` | `STRING` | 业务类型 |
| `one_table_use` | `DOUBLE` | 桌均消耗 |
| `candidate_value` | `DOUBLE` | 消耗量 |
| `real_qty_between` | `DOUBLE` | 桌数/营业额 |
| `t1` | `DATETIME` | 期初时间 |
| `t2` | `DATETIME` | 期末时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
