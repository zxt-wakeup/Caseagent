<!-- generated-from-code-ddl -->
# `alg_prd.ads_dish_recommend_hot_list_verify_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/BI报表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `list_code` | `STRING` | 榜单id |
| `list_name` | `STRING` | 榜单名称 |
| `list_level` | `STRING` | 榜单级别（3门店、2区域、1全国） |
| `adb_time` | `STRING` | 业务时间 |
| `version` | `STRING` | 版本号 |
| `cnt_dish_code` | `DOUBLE` | 菜品数量 |
| `sales_qty` | `DOUBLE` | 菜品销量 |
| `dish_ftn` | `DOUBLE` | 菜品数量波动率 |
| `sales_qty_ftn` | `DOUBLE` | 菜品销量波动率 |
| `etl_time` | `STRING` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
