# argo_2.ads_yq_dish_pkg_nums_df

## 来源任务
- `knowledge/code/ads_yq_dish_pkg_nums_df.sql`
- `knowledge/code/de_qbi_ads_yq_dish_pkg_nums_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | pos门店id |
| `order_time` | `STRING` | 下单日期 |
| `pkg_code` | `STRING` | 套餐编码 |
| `pkg_name` | `STRING` | 套餐名称 |
| `pkg_sale_count` | `BIGINT` | 套餐售卖数量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
