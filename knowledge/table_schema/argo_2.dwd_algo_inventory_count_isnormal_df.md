# argo_2.dwd_algo_inventory_count_isnormal_df

## 来源任务
- `knowledge/code/dwd_algo_inventory_count_isnormal_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `customer_code` | `STRING` |  |
| `store_code` | `STRING` |  |
| `change_time` | `DATETIME` | 库存流水收货入库时间 |
| `standard_quantity` | `STRING` | 标准规格 |
| `change_amount` | `STRING` | 盘差 |
| `material_unit` | `STRING` | 单位 |
| `check_time` | `DATETIME` | 最近盘点核查时间 |
| `complete_time` | `DATETIME` | 最近盘点完成时间 |
| `sorting_inventory` | `STRING` | 盘点库存 |
| `add_goods` | `STRING` | 收货入库 |
| `is_normal` | `STRING` | 最近盘点是否正常 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
