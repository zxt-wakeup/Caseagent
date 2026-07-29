<!-- generated-from-code-ddl -->
# `argo_2_dev.ads_argo_position_shift_dish_hour_df`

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
| `hh` | `INT` | 小时 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `standard_name` | `STRING` | 菜品规格 |
| `category_name` | `STRING` | 菜品分类 |
| `source_group_role_code` | `STRING` | 原岗位编码 |
| `source_group_role_name` | `STRING` | 原岗位名称 |
| `target_group_role_code` | `STRING` | 建议岗位编码 |
| `target_group_role_name` | `STRING` | 建议岗位名称 |
| `window_can_prepare` | `STRING` | 上菜房是否可备 |
| `hour_sale_cnt` | `DOUBLE` | 小时预测销量 |
| `prepare_standard_seconds` | `DECIMAL(38,18)` | 备菜标准工时秒 |
| `sum_time` | `DECIMAL(38,18)` | 小时预测备菜工时秒 |
| `transfer_type` | `STRING` | ORIGINAL原岗位保留/TRANSFER平移 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
