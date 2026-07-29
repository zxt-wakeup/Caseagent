<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_algo_dish_new_theory_sales_num_wxy0624`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/新品理论销量测试取数.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `updown_time` | `STRING` | 上架时间 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `high_peak` | `DOUBLE` | 高峰理论销量 |
| `low_peak` | `DOUBLE` | 低峰理论销量 |
| `use_date` | `STRING` | 计算日期 |
| `dish_peak_value` | `DOUBLE` | 当天理论销量 |
| `sale_quantity` | `DOUBLE` | 当天实际销量 |
| `standard_name` | `STRING` | 菜品规格 |
| `forecast_qty` | `DOUBLE` | 预测数量 |
| `calculate_tables` | `DOUBLE` | 预测桌数 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
