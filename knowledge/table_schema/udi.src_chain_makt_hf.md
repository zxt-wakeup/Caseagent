<!-- generated-from-code-ddl -->
# `udi.src_chain_makt_hf`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0112sap物料库存数据迁移.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mandt` | `STRING` | 集团 |
| `matnr` | `STRING` | 物料编号 |
| `spras` | `STRING` | 语言代码 |
| `maktx` | `STRING` | 物料描述 |
| `maktg` | `STRING` | 匹配码的大写物料描述 |
| `etl_flag` | `STRING` |  |
| `etl_date` | `STRING` |  |
| `etl_time` | `DATETIME` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
