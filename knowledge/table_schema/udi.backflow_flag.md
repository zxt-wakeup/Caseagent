# udi.backflow_flag

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_shelflife_rel_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `key` | `STRING` | key |
| `value` | `BIGINT` | 版本号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
