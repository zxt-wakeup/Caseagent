<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_white_features_hi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ads_white_features_hi.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mbr_mobile` | `STRING` | 会员手机号 |
| `mbr_id` | `STRING` | 会员id |
| `mbr_level_name` | `STRING` | 会员等级 |
| `device_cnt` | `STRING` | 近30天设备数量 |
| `pos_cnt` | `STRING` | 近30天消费次数 |
| `pos_city` | `STRING` | 近30天消费城市数量 |
| `etl_time` | `DATETIME` | etl_time |
| `adb_date` | `STRING` | adb_date |
| `adb_time` | `DATETIME` | adb_time |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
