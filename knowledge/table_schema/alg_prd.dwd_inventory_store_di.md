<!-- generated-from-code-ddl -->
# `alg_prd.dwd_inventory_store_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/门店盘点模型表_自研模型.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | pos门店id |
| `store_name` | `STRING` | 门店名称 |
| `manager_region_id` | `STRING` | 大区经理编码 |
| `manager_region_name` | `STRING` | 大区经理名称 |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `city_name` | `STRING` | 城市名称 |
| `store_status_name` | `STRING` | 营业状态 |
| `buss_table_assess` | `STRING` | 考核桌数 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_id` | `STRING` | 物料大类编码 |
| `parent_category_name` | `STRING` | 物料大类名称 |
| `category_id` | `STRING` | 物料小类编码 |
| `category_name` | `STRING` | 物料小类名称 |
| `inventory_date` | `STRING` | 业务日期(盘点日期yyyymmdd) |
| `inventory_type` | `STRING` | 盘点类别编码 |
| `inventory_name` | `STRING` | 盘点类别名称(0盘亏/1盘盈/2正常) |
| `inventory_diff` | `DOUBLE` | 盘差数量 |
| `etl_time` | `DATETIME` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
