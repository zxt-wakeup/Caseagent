# argo_2.ads_argo_authenticity_inventory_details_df

## 来源任务
- `knowledge/code/ads_argo_authenticity_inventory_details_df.sql`
- `knowledge/code/de_qbi_ads_argo_authenticity_inventory_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 日期 |
| `store_name` | `STRING` | 门店名称 |
| `task_type` | `STRING` | 任务类型 |
| `material_code` | `STRING` | 盘点物料编码 |
| `material_name` | `STRING` | 盘点物料名称 |
| `parent_category_name` | `STRING` | 物料类别 |
| `material_unit_name` | `STRING` | 物料单位 |
| `inventory_num` | `STRING` | 盘点数量 |
| `change_amount` | `STRING` | 盘点差异 |
| `available_stock` | `STRING` | 盘点前可用库存 |
| `inventory_user_name` | `STRING` | 盘点人员 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
