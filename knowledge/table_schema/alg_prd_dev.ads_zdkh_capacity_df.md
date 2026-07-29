<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_zdkh_capacity_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/门店库容.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shopid` | `STRING` | pos的门店id |
| `shopname` | `STRING` | 门店名称 |
| `capacity_sum` | `STRING` | 库容数量 |
| `adb_time` | `STRING` | 业务日期 |
| `etl_time` | `STRING` | 插入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
