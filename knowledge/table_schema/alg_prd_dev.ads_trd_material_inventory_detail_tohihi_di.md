<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_trd_material_inventory_detail_tohihi_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/酒水盘点上嗨嗨建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `data_time` | `STRING` | 盘点时间 |
| `store_name` | `STRING` | 门店名称 |
| `store_code` | `STRING` | 门店code |
| `manager_region_name` | `STRING` | 大区经理 |
| `is_check` | `STRING` | 是否盘点 |
| `should_check` | `STRING` | 是否应该盘点 |
| `should_check_manual` | `STRING` | 是否配置该门店需要盘点 |
| `total_less_amonut` | `DOUBLE` | 盘差量 |
| `total_more_amonut` | `DOUBLE` | 盘盈量 |
| `total_diff_amonut` | `DOUBLE` | 总盘差 |
| `total_less_money` | `DOUBLE` | 盘差金额 |
| `total_more_money` | `DOUBLE` | 盘盈金额 |
| `total_diff_money` | `DOUBLE` | 总盘差金额 |
| `etl_time` | `STRING` | etl_time |
| `city_name` | `STRING` | 城市 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
