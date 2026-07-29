<!-- generated-from-code-ddl -->
# `alg_prd.dwd_forecast_package_marketing_info_hzy_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/实际订货数分析.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `package_dish_name` | `STRING` | 套餐名称 |
| `package_dish_code` | `STRING` | 套餐编码 |
| `is_marketing` | `STRING` | 是否营销 |
| `heat_judge` | `STRING` | 热度预判(无低中高) |
| `adjust_factor` | `DOUBLE` | 后处理系数(默认1) |
| `activity_remark` | `STRING` | 活动备注 |
| `activity_scope` | `STRING` | 活动范围 |
| `calc_log` | `STRING` | 加工日志 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
