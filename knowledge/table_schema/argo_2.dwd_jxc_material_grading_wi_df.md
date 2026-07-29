# argo_2.dwd_jxc_material_grading_wi_df

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_material_grading_wi_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `parent_category_id` | `STRING` | 物料父类编码 |
| `pos_store_id` | `STRING` | POS门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `sale_quantity` | `STRING` | 物料销量 |
| `qty_sum` | `STRING` | 物料销量累加 |
| `qty_total` | `STRING` | 物料大类总销量 |
| `qty_tag` | `STRING` | 累加占大类销量比例 |
| `is_abc` | `STRING` | SABC品 |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
