<!-- generated-from-code-ddl -->
# `argo_2_dev.dwd_jxc_dish_hour_sales_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/小时销量事实表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | POS门店ID(pos_store_id) |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `biz_date` | `STRING` | 业务日yyyymmdd(08:00~次日08:00) |
| `biz_hour` | `BIGINT` | 自然小时0~23 |
| `biz_hour_seq` | `BIGINT` | 业务日内小时序号:8->0,9->1,...,7->23 |
| `order_ds` | `STRING` | 订单自然日yyyymmdd |
| `sale_qty` | `DOUBLE` | 小时销量(quantity汇总) |
| `order_cnt` | `BIGINT` | 小时订单行数 |
| `table_cnt` | `BIGINT` | 小时涉及桌台数(distinct table_bill_id) |
| `cum_sale_qty` | `DOUBLE` | 业务日内从8点到biz_hour累计销量(含当前小时) |
| `is_observed` | `BIGINT` | 是否有观测销量: sale_qty>0 为1 |
| `etl_time` | `DATETIME` | 写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区=业务日biz_date |
