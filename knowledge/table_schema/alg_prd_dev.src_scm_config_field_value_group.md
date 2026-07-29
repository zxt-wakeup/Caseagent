<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_scm_config_field_value_group`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/建表sql.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `INT` | 主键Id |
| `module_type_id` | `INT` | 模块下自增id |
| `module_type` | `STRING` | 模块类型，标识适用的功能模块 |
| `config_values_json` | `STRING` | 配置值的json形式,中台使用 |
| `effect_time` | `TIMESTAMP` | 生效时间 |
| `failure_time` | `TIMESTAMP` | 失效时间 |
| `status` | `INT` | 数据状态（0-有效，1-失效） |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `config_id` | `INT` | 配置类型表ID |
| `priority` | `INT` | 优先级 |
| `config_view_json` | `STRING` | 前端json |
| `create_name` | `STRING` | 创建人 |
| `update_name` | `STRING` | 更新人 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
