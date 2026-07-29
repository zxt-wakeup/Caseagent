<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_algo_abnormal_theory_sales_num_v2`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/异常场景理论销量测试取数.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `standard_name` | `STRING` | 菜品规格 |
| `use_date` | `STRING` | 计算日期 |
| `date_attribute` | `STRING` | 日期属性 |
| `high_tables` | `DOUBLE` | 高峰桌数 |
| `low_tables` | `DOUBLE` | 低峰桌数 |
| `calculate_tables` | `DOUBLE` | 预测桌数 |
| `history_high_click` | `DOUBLE` | 历史高峰点击率 |
| `history_low_click` | `DOUBLE` | 历史低峰点击率 |
| `hist_theory_sales` | `DOUBLE` | 历史桌数均值理论销量 |
| `theory_sales` | `DOUBLE` | 当天预测理论销量 |
| `sale_quantity` | `DOUBLE` | 当天实际销量 |
| `forecast_qty` | `DOUBLE` | 预测数量 |
| `real_table` | `DOUBLE` | 实际桌数 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
