<!-- generated-from-code-ddl -->
# `alg_prd_dev.dws_forecast_dish_calss_result_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/菜品分类表结构修改.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `dish_type_children_code` | `STRING` | 菜品小类编码 |
| `forecast_date` | `STRING` | 预测日 |
| `forecast_qty` | `STRING` | 预测销量 |
| `calc_log` | `STRING` | 预测日志 |
| `version` | `STRING` | 版本号 |
| `source` | `STRING` | 来源 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
