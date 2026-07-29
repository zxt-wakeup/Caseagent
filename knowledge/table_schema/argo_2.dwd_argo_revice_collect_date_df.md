# argo_2.dwd_argo_revice_collect_date_df

## 来源任务
- `knowledge/code/dwd_argo_revice_collect_date_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `order_code` | `STRING` | 订单号 |
| `material_code` | `STRING` | 物料编码 |
| `gaia_product_code` | `STRING` | GAIA 系统商品CODE |
| `line_no` | `BIGINT` | 行号 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
