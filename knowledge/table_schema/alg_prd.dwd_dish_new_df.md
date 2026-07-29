# alg_prd.dwd_dish_new_df

## 来源任务
- `knowledge/code/dwd_dish_new_final_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `area_city_id` | `STRING` | 城市 |
| `pro_id` | `STRING` | 省份 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_type_children_code` | `STRING` | 分类编码 |
| `dish_type_children_name` | `STRING` | 分类名称 |
| `dish_name` | `STRING` | 菜品名称 |
| `sx_effect_time` | `STRING` | 上新时间 |
| `qty_a` | `STRING` | A类平均值 |
| `qty_b` | `STRING` | B类平均值 |
| `qty_c` | `STRING` | C类平均值 |
| `standard_name` | `STRING` | 规格信息 |
| `dish_dd` | `STRING` | 菜品售卖天数 |
| `qty_a_d` | `STRING` | 低峰A类平均值 |
| `qty_b_d` | `STRING` | 低峰B类平均值 |
| `qty_c_d` | `STRING` | 低峰C类平均值 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
