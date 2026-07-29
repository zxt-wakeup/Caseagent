<!-- generated-from-code-ddl -->
# `alg_prd.dwd_forecast_package_model_new_hzy_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/套餐字段.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `package_dish_code` | `STRING` | 套餐编码 |
| `adb_time` | `STRING` | 预测日期 |
| `pred_pos_cnt` | `DOUBLE` | 预测套餐销量 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
