# argo_2.src_scm_sales_order_usage_df

## 来源任务
- `knowledge/code/dwd_argo_revice_collect_date_df.sql`
- `knowledge/code/src_scm_sales_order_usage_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `sales_order_id` | `STRING` | 销售单id |
| `shop_id` | `STRING` | 门店id |
| `usage_type` | `STRING` | 用途 |
| `collect_type_code` | `STRING` | 领用类型编码 |
| `collect_type_name` | `STRING` | 领用类型名称 |
| `creator` | `STRING` | 创建人编码 |
| `creator_code` | `STRING` | 创建人姓名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `modifier` | `STRING` | 修改人编码 |
| `modifier_code` | `STRING` | 修改人姓名 |
| `modify_time` | `TIMESTAMP` | 修改时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
