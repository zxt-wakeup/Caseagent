# argo_2.dwd_algo_dish_new_days_type_df

## 来源任务
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `updown_time` | `STRING` | 上架时间 |
| `dish_updown_type` | `STRING` | 上架类型 |
| `dish_dd` | `STRING` | 新品已售天数 |
| `dish_new_online_dd` | `STRING` | 新品上线天数 |
| `is_new_type` | `STRING` | 新品类型：1有销售记录，2有对标品，3纯新品 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
