<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_scm_config_field_mapping`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表sql.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `INT` | 主键Id |
| `source_table` | `STRING` | 源表名 |
| `source_field` | `STRING` | 源字段名 |
| `alias` | `STRING` | 别名 |
| `alias_code` | `STRING` | 别名编码 |
| `data_type` | `STRING` | 数据类型 |
| `field_type` | `INT` | 区分是自建属性还是关联表属性（0是固定属性，1是自建属性,3:计算值,4:筛选值） |
| `module_type` | `STRING` | 模块类型，标识适用的功能模块 |
| `status` | `INT` | 数据状态（0-启用，1-不启用） |
| `sort` | `INT` | 字段排序 |
| `comment` | `STRING` | 字段说明 |
| `config_id` | `INT` | 配置类型表ID |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `input` | `STRING` | select:自定义枚举选择的值 advance-select:自定义输入框 |
| `choices` | `STRING` | input 是select的这个有值 |
| `modified` | `STRING` | 修改人 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
