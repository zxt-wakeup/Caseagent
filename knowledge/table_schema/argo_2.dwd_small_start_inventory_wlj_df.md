# argo_2.dwd_small_start_inventory_wlj_df

## 来源任务
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `top_table2` | `STRING` | 单物料高峰 |
| `low_table2` | `STRING` | 单物料低峰 |
| `re_top_table2` | `STRING` | 物料集高峰 |
| `re_low_table2` | `STRING` | 物料集低峰 |
| `one_table_use` | `STRING` | 单物料点击率 |
| `re_table_use` | `STRING` | 物料集点击率 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
