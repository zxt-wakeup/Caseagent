# argo_2.dwd_ipms_dish_sales_df

## 来源任务
- `knowledge/code/ads_yq_dish_pkg_nums_df.sql`
- `knowledge/code/ads_yq_dish_sales_num_df.sql`
- `knowledge/code/de_ipms_yq_not_dish_unicode_data_df.py`
- `knowledge/code/dwd_ipms_dish_sales_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `order_id` | `STRING` | 订单id |
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | pos门店id |
| `version` | `STRING` | 版本 |
| `create_by` | `STRING` | 创建者 |
| `update_by` | `STRING` | 修改者 |
| `create_time` | `STRING` | 创建时间 |
| `update_time` | `STRING` | 修改时间 |
| `data_state` | `STRING` | 数据状态 |
| `dish_code` | `STRING` | 菜品编码 |
| `sku_code` | `STRING` | 商龙菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_quantity` | `BIGINT` | 菜品数量 |
| `dish_unit_name` | `STRING` | 菜品单位名称 |
| `order_time` | `STRING` | 下单时间 |
| `brand_code` | `STRING` | 品牌编码，315-焰请 |
| `sku_type` | `STRING` | 商品类型 |
| `pkg_code` | `STRING` | 套餐编码 |
| `pkg_name` | `STRING` | 套餐名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
