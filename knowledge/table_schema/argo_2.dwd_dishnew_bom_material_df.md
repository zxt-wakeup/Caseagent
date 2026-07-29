# argo_2.dwd_dishnew_bom_material_df

## 来源任务
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_new_material_sale_trend_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dws_algo_new_material_sale_trend_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `is_type` | `STRING` | 新品类型(有历史销量:1;有对标品:2;纯新品:3) |
| `if_buffer` | `STRING` | 是否手工buffer |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
