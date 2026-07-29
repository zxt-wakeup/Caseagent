# argo_2.dwd_dish_basck_classify_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_dish_basck_classify_df.sql`
- `knowledge/code/dwd_dish_level_ABC_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_stagint_jxc_dish_on_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | 门店id |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `category_name` | `STRING` | 后台分类名称 |
| `category_id` | `STRING` | 后台分类id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
