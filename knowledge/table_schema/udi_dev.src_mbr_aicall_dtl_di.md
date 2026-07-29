<!-- generated-from-code-ddl -->
# `udi_dev.src_mbr_aicall_dtl_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/create_table__4.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `chat_round` | `BIGINT` |  |
| `call_instance_id` | `STRING` |  |
| `finish_status_desc` | `STRING` |  |
| `call_job_id` | `STRING` |  |
| `customer_telephone` | `STRING` |  |
| `call_job_name` | `STRING` |  |
| `customer_name` | `STRING` |  |
| `duration` | `BIGINT` |  |
| `finish_status` | `BIGINT` |  |
| `luyin_oss_url` | `STRING` |  |
| `call_instance_status` | `BIGINT` |  |
| `user_properties` | `STRING` |  |
| `start_time` | `STRING` |  |
| `end_time` | `STRING` |  |
| `result_list` | `STRING` |  |
| `call_properties` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
