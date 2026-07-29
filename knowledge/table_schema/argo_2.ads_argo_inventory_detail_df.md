# argo_2.ads_argo_inventory_detail_df

## 来源任务
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/de_qbi_ads_argo_inventory_detail_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `count_type` | `STRING` | 盘点类型 |
| `material_code` | `STRING` | 盘点物料编码 |
| `material_name` | `STRING` | 盘点物料名称 |
| `parent_category_name` | `STRING` | 盘点物料类别 |
| `material_unit` | `STRING` | 盘点物料单位 |
| `sorting_inventory` | `DECIMAL(38,18)` | 盘点数量 |
| `change_amount` | `DECIMAL(38,18)` | 盘点差异 |
| `available_stock` | `DECIMAL(38,18)` | 盘点前可用库存 |
| `abs_change_amount` | `DECIMAL(38,18)` | 盘点差异绝对值 |
| `zql` | `DECIMAL(38,18)` | 盘点准确率 |
| `inventory_user_name` | `STRING` | 盘点人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
