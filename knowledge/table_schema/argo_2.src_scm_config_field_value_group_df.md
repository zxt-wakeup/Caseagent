# argo_2.src_scm_config_field_value_group_df

## 来源任务
- `knowledge/code/src_scm_config_field_value_group_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `module_type_id` | `BIGINT` |  |
| `module_type` | `STRING` |  |
| `config_values_json` | `STRING` |  |
| `effect_time` | `DATETIME` |  |
| `failure_time` | `DATETIME` |  |
| `status` | `BIGINT` |  |
| `create_time` | `DATETIME` |  |
| `update_time` | `DATETIME` |  |
| `config_id` | `BIGINT` |  |
| `priority` | `BIGINT` |  |
| `config_view_json` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
