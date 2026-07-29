<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_jxc_execute_monitor_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0605收货执行监控系统报表需求.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `manager_region_name` | `STRING` | 大区经理 |
| `city_name` | `STRING` | 城市 |
| `manager_name` | `STRING` | 店经理 |
| `shop_name` | `STRING` | 门店名称 |
| `receive_bill_id` | `STRING` | 收货任务编码 |
| `open_bill_id` | `STRING` | 订单code |
| `delivery_method` | `STRING` | 送货类型 |
| `receive_date` | `DATETIME` | 交货日期 |
| `create_time` | `DATETIME` | 下单时间 |
| `receiving_time` | `DATETIME` | 签收时间 |
| `is_bd` | `STRING` | 是否补单 |
| `sjc` | `DOUBLE` | 时间差 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
