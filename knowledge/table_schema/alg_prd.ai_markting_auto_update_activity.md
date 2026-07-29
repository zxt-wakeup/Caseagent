<!-- generated-from-code-ddl -->
# `alg_prd.ai_markting_auto_update_activity`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/草稿纸.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `send_time` | `STRING` | 发送时间 |
| `strategy_name` | `STRING` | 策略名称 |
| `channel` | `STRING` | 渠道 |
| `group_name` | `STRING` | 分组 |
| `crowd_package_id` | `STRING` | 人群包ID |
| `activity_id` | `STRING` | 活动ID |
| `coupon_id` | `STRING` | 券ID |
| `store_reason` | `STRING` | 到店理由 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
