<!-- generated-from-code-ddl -->
# `alg_prd.ads_mbr_marketing_user_coupon_type_record_uplift`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/select_max_coupon_typev2_forecast_feature_0214.sql`、`knowledge/code/select_max_coupon_typev2_forecast_feature_0221.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mbr_id` | `STRING` |  |
| `uplift` | `DOUBLE` |  |
| `t1_value` | `DOUBLE` |  |
| `t2_value` | `DOUBLE` |  |
| `user_type` | `INT` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
