<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_algo_guqing_theory_sales_num_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/动促理论销量取数.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `high_click_rate` | `DOUBLE` | 历史高峰点击率 |
| `low_click_rate` | `DOUBLE` | 历史低峰点击率 |
| `use_date` | `STRING` | 计算日期 |
| `calculate_tables` | `DOUBLE` | 预测桌数 |
| `fac_num` | `DOUBLE` | 当天理论销量 |
| `sale_quantity` | `DOUBLE` | 当天实际销量 |
| `forecast_qty` | `DOUBLE` | 预测数量 |
| `shop_table_num` | `DOUBLE` | 实际桌数 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
