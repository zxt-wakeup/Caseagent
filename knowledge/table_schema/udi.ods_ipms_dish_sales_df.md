# udi.ods_ipms_dish_sales_df

## 来源任务
- `knowledge/code/ads_mbr_tripartite_coupon_activity_df2.sql`
- `knowledge/code/dwd_ipms_dish_sales_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `order_id` | `STRING` | 订单号 |
| `section_key` | `STRING` | 切片key |
| `section_value` | `STRING` | 切片value |
| `version` | `BIGINT` | 版本 |
| `create_by` | `STRING` |  |
| `update_by` | `STRING` |  |
| `create_time` | `TIMESTAMP` |  |
| `update_time` | `TIMESTAMP` |  |
| `data_state` | `BIGINT` | 数据状态 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
