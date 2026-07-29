# argo_2.ads_argo_inventory_accuracy_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `zql` | `DECIMAL(38,18)` | 盘点准确率 |
| `zql_score` | `DOUBLE` | 盘点准确率扣除分数 |
| `change_amount` | `DECIMAL(38,18)` | 盘点差异绝对值 |
| `available_stock` | `DECIMAL(38,18)` | 盘点前可用库存和 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
