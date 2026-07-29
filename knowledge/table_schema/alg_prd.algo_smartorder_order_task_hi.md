<!-- generated-from-code-ddl -->
# `alg_prd.algo_smartorder_order_task_hi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/自动开货预测部分.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `version` | `STRING` | 版本号 |
| `calc_date` | `STRING` | 计算日 |
| `calc_hour` | `STRING` | 计算小时 |
| `create_time` | `DATETIME` | 创建时间 |
| `finish_time` | `DATETIME` | 结束时间 |
| `status_code` | `STRING` | 状态编码 |
| `status_msg` | `STRING` | 状态结构 |
| `run_log` | `STRING` | 校验日志 |
| `order_cnt` | `STRING` | 取数范围 |
| `success_order_cnt` | `INT` | 成功数量 |
| `error_order_cnt` | `INT` | 失败数量 |
| `warning_order_cnt` | `INT` | 警告数量 |
| `conf` | `STRING` | 资源配置 |
| `order_conf` | `STRING` | 取数明细 |
| `source` | `STRING` | 状态 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
