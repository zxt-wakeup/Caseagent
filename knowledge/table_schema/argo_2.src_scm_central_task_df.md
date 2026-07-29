# argo_2.src_scm_central_task_df

## 来源任务
- `knowledge/code/src_scm_central_task_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `task_name` | `STRING` | 任务名称 |
| `kpad_task_name` | `STRING` | kapd_显示任务名称 |
| `task_code` | `STRING` | 任务编号 |
| `task_code_group` | `STRING` | 任务编号组 |
| `task_type` | `STRING` | 任务类型 |
| `task_type_code` | `STRING` | 任务类型code |
| `task_cycle_id` | `STRING` | 任务周期1,2,3,4,5,6,7 |
| `task_status` | `STRING` | 1:待下发2:待接取;3:下发失败;4:暂停下发;5:已停止;6:未开始;7:进行中;8:已撤销;9:待复核;10:已完成;11:已超时 |
| `task_begin_time` | `TIMESTAMP` | 任务开始时间 |
| `task_end_time` | `TIMESTAMP` | 任务结束时间 |
| `task_circulate_begin_time` | `TIMESTAMP` | 循环时间开始 |
| `task_circulate_end_time` | `TIMESTAMP` | 循环时间结束 |
| `tdate` | `BIGINT` | t+几 |
| `month_days` | `STRING` | 每月几号,逗号分隔 |
| `before_month_day` | `BIGINT` | 月底前几号 |
| `last_day` | `STRING` | Y:每月最后一天 |
| `all_store` | `STRING` | 是否全部门店0:全部；1:非全部；2大区选择 |
| `task_circulate` | `STRING` | EVERYDAY：每天；WEEKLY：每周；MONTHLY：每月 |
| `task_circulate_type` | `STRING` | MANY：多次；ONE：单次 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `dr` | `STRING` | Y删除；N未删除 |
| `etl_time` | `BIGINT` | 下发数据版本号 |
| `operation_code` | `STRING` | 操作人code |
| `operation_name` | `STRING` | 操作人名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `piecework_rule_code` | `STRING` | 计件规则编码 |
| `piecework_pricing_unit` | `STRING` | 计价单位 |
| `piecework_unit_price` | `DECIMAL(38,18)` | 计件单价 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
