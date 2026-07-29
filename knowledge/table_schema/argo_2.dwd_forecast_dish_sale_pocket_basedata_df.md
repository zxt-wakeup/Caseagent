# argo_2.dwd_forecast_dish_sale_pocket_basedata_df

## 来源任务
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_pocket_basedata_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `is_dish_code` | `STRING` | 是否dish_code |
| `sale_quantity` | `BIGINT` | 销量 |
| `person_cou` | `BIGINT` | 当天就餐人数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
