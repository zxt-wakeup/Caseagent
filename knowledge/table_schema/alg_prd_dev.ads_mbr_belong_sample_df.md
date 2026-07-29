<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_mbr_belong_sample_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/create_table__3.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` |  |
| `belong_store_code` | `STRING` |  |
| `mbr_id` | `STRING` |  |
| `mbr_level_code` | `STRING` |  |
| `adb_time` | `STRING` |  |
| `data_time` | `DATETIME` |  |
| `etl_time` | `DATETIME` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
