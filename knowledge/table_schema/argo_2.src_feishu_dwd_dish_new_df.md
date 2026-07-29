# argo_2.src_feishu_dwd_dish_new_df

## 来源任务
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/src_feishu_dwd_dish_new_df.py`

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
| `yy_abc` | `STRING` | 运营修改ABC品 |
| `abs_buffer` | `STRING` | abcbuffer |
| `re_dish_unicode` | `STRING` | 替换菜品短编码 |
| `re_dish_name` | `STRING` | 替换菜品名称 |
| `dish_dd` | `STRING` | 菜品销售天数 |
| `yxj` | `STRING` | 优先级 |
| `qy_yxj` | `STRING` | 全员优先级 |
| `sheet_token` | `STRING` |  |
| `sheet_id` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
