<!-- generated-from-code-ddl -->
# `alg_prd.ads_forecast_dish_sale_pro_dis_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ads_forecast_dish_sale_pro_dis_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `biz_date` | `STRING` | 销售日 |
| `forecast_std` | `STRING` | 销量预测标准差 |
| `forecast_version` | `STRING` | 版本 |
| `source` | `STRING` | 来源 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
