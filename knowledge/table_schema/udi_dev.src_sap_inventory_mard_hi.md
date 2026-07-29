<!-- generated-from-code-ddl -->
# `udi_dev.src_sap_inventory_mard_hi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0713盘点大盘MARD数据推送.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mandt` | `STRING` | 集团 |
| `matnr` | `STRING` | 物料编码 |
| `werks` | `STRING` | 工厂 |
| `lgort` | `STRING` | 库存地点 |
| `pstat` | `STRING` | 维护状态 |
| `lvorm` | `STRING` | 在库存地点级标记要删除的物料 |
| `labst` | `DOUBLE` | 非限制使用的估价的库存  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
