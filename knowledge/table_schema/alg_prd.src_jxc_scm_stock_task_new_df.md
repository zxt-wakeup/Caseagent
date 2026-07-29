# alg_prd.src_jxc_scm_stock_task_new_df

## 来源任务
- `knowledge/code/dwd_consume_material_change_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `task_name` | `STRING` |  |
| `task_code` | `STRING` |  |
| `task_code_group` | `STRING` |  |
| `task_type` | `STRING` |  |
| `task_type_code` | `STRING` |  |
| `task_cycle_id` | `STRING` |  |
| `task_status` | `STRING` |  |
| `task_begin_time` | `DATETIME` |  |
| `task_end_time` | `DATETIME` |  |
| `task_circulate_begin_time` | `DATETIME` |  |
| `task_circulate_end_time` | `DATETIME` |  |
| `tdate` | `BIGINT` |  |
| `month_days` | `STRING` |  |
| `before_month_day` | `BIGINT` |  |
| `last_day` | `STRING` |  |
| `operation_code` | `STRING` |  |
| `operation_name` | `STRING` |  |
| `operation_dept` | `STRING` |  |
| `all_store` | `STRING` |  |
| `status` | `STRING` |  |
| `dr` | `STRING` |  |
| `creator` | `STRING` |  |
| `modifier` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `update_time` | `DATETIME` |  |
| `etl_time` | `BIGINT` |  |
| `task_circulate` | `STRING` |  |
| `task_circulate_type` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
