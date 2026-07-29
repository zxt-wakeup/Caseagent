# alg_prd.dwd_algo_material_price_df

## 来源任务
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage_strategy.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `customer_id` | `STRING` | 门店信息对应customer_code |
| `product_id` | `STRING` | 物料信息对应source_code |
| `price` | `STRING` | 价格 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
