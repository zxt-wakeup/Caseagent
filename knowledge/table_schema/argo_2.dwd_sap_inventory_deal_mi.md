# argo_2.dwd_sap_inventory_deal_mi

## 来源任务
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_sap_inventory_deal_mi.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `sap_store_id` | `STRING` | 蜀海门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 父类名称 |
| `busi_date` | `STRING` | 业务日期 |
| `inventory` | `DOUBLE` | 库存 |
| `reduce_sale` | `DOUBLE` | 销量 |
| `ms` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` | 日期 |
