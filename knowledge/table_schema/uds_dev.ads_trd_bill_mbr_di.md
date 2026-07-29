<!-- generated-from-code-ddl -->
# `uds_dev.ads_trd_bill_mbr_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0517刘曼谛_账单会员看板.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 营业日期 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `bill_no` | `STRING` | 账单编号 |
| `open_time` | `DATETIME` | 开台时间 |
| `bill_time` | `DATETIME` | 结账时间 |
| `is_mbr` | `STRING` | 是否登录会员 |
| `stand_emp_id` | `STRING` | 看台服务员ID |
| `stand_emp_name` | `STRING` | 看台服务员姓名 |
| `table_no` | `BIGINT` | 桌位名称 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
