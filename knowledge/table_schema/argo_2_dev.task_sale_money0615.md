<!-- generated-from-code-ddl -->
# `argo_2_dev.task_sale_money0615`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/门店销售额.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `busi_date` | `STRING` | 日期 |
| `pay_money` | `STRING` | 营业额 |
| `task_sale_money` | `DOUBLE` | 动促优惠额 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
