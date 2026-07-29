<!-- generated-from-code-ddl -->
# `uds_dev.ads_mbr_member_bill_channel_weight_mi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/11.ads_mbr_member_bill_channel_mi优惠权重.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `adb_time` | `STRING` | 业务时间 |
| `etl_time` | `DATETIME` | 数据时间 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `activity_parent_type` | `STRING` | 父活动类型 |
| `activity_type` | `STRING` | 子活动类型 |
| `activity_name` | `STRING` | 活动名称 |
| `busi_table_cou_weight` | `DOUBLE` | 统计桌数_权重 |
| `table_num_assess_before_weight` | `DOUBLE` | 考核桌数_折算前_权重 |
| `table_num_assess_weight` | `DOUBLE` | 考核桌数_权重 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` |  |
