# argo_2.ads_yq_dish_sales_num_df

## 来源任务
- `knowledge/code/ads_yq_dish_sales_num_df.sql`
- `knowledge/code/de_qbi_ads_yq_dish_sales_num_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | pos门店id |
| `order_time` | `STRING` | 下单日期 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `sale_qty` | `BIGINT` | 菜品数量 |
| `dish_unit_name` | `STRING` | 菜品单位名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
