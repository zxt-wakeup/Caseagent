# argo_2.dwd_dish_new_final_df

## 来源任务
- `knowledge/code/dwd_algo_dish_forecast_refine_di.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `dish_type_children_code` | `STRING` | 菜品分类 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `forecast_date` | `STRING` | 预测日期 |
| `forecast_qty` | `STRING` | 预测销量 |
| `calc_log` | `STRING` | 预测销量 |
| `version` | `STRING` | 版本号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
