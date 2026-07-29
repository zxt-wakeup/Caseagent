# argo_2.dwd_algo_material_order_num_df

## 来源任务
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_order_num_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `order_real_json` | `STRING` | 门店近2周下单情况 |
| `order_real_rate` | `STRING` | 同一订货数下单占比 |
| `order_date_real_order` | `STRING` | 最常用订货数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
