# argo_2.dim_jxc_dish_base_df

## 来源任务
- `knowledge/code/dim_jxc_dish_base_df.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店POS系统ID |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `is_sale` | `BIGINT` | 是否在售 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
