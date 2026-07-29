<!-- generated-from-code-ddl -->
# `argo_2_dev.ads_argo_position_shift_dish_detail_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/sql_test1.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `data_type` | `STRING` | 日期类型 |
| `source_position_code` | `STRING` | 原无人岗位编码 |
| `source_position_name` | `STRING` | 原无人岗位名称 |
| `source_priority` | `BIGINT` | 原无人岗位优先级 |
| `target_position_code` | `STRING` | 目标有人岗位编码 |
| `target_position_name` | `STRING` | 目标有人岗位名称 |
| `target_priority` | `BIGINT` | 目标有人岗位优先级 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `window_can_prepare` | `STRING` | 上菜房是否可备 |
| `total_hour_sale_cnt` | `DOUBLE` | 单日预测备菜量 |
| `total_prepare_seconds` | `BIGINT` | 单日预测备菜工时秒 |
| `target_gap_seconds_before` | `BIGINT` | 目标岗位原始缺口秒 |
| `is_fallback` | `STRING` | 是否分配至最低优先级兜底岗位 |
| `assign_reason` | `STRING` | 分配原因 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
