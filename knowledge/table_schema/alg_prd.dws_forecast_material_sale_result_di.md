<!-- generated-from-code-ddl -->
# `alg_prd.dws_forecast_material_sale_result_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/物料级预测模型融合建表语句.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `stock_unit` | `STRING` | 库存名称 |
| `biz_date` | `STRING` | 销售日 |
| `forecast_qty` | `FLOAT` | 预测量 |
| `forecast_version` | `STRING` | 版本 |
| `source` | `STRING` | 来源 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据时间 |
| `flag` | `INT` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `parent_category_id` | `STRING` |  |
