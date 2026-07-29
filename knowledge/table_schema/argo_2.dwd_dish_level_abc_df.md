# argo_2.dwd_dish_level_abc_df

## 来源任务
- `knowledge/code/dwd_dish_level_ABC_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 店 |
| `store_name` | `STRING` | 店名 |
| `dish_type_children_code` | `STRING` | 类 |
| `dish_type_children_name` | `STRING` | 类名 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜名 |
| `sale_quantity` | `DOUBLE` | 销量 |
| `qty_sum` | `DOUBLE` | 累加值 |
| `qty_total` | `DOUBLE` | 总销量 |
| `qty_tag` | `DOUBLE` | 占总类别比例 |
| `is_abc` | `STRING` | ABC等级 |
| `etl_time` | `STRING` | etl_time |
| `pos_store_id` | `STRING` | pos门店id |
| `ws` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ws` | `STRING` |  |
