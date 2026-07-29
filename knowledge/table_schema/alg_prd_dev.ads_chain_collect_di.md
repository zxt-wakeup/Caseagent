<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_chain_collect_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/ads_chain_scm_collect_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `collect_time` | `DATETIME` | 业务时间 |
| `shop_name` | `STRING` | 门店名称 |
| `parent_category_name` | `STRING` | 一级分类 |
| `tegory_name` | `STRING` | 二级分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `collect_number` | `STRING` | 数量 |
| `material_unit_name` | `STRING` | 单位 |
| `sap_number` | `STRING` | 合计SAP数量 |
| `material_base_unit_code` | `STRING` | SAP基本单位 |
| `unit_price` | `STRING` | 单价 |
| `total_price` | `STRING` | 金额 |
| `collect_type_name` | `STRING` | 领用类型 |
| `collect_reason` | `STRING` | 领用备注 |
| `general_ledger_name` | `STRING` | 总账科目 |
| `cost_name` | `STRING` | 成本中心 |
| `prctr_text` | `STRING` | 利润中心 |
| `sap_pz` | `STRING` | 凭证编码 |
| `charge_against_status` | `STRING` | 领用状态 |
| `collect_status` | `STRING` | 过账状态 |
| `etl_time` | `DATETIME` | etl_time |
| `adb_date` | `STRING` | adb_date |
| `adb_time` | `DATETIME` | adb_time |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
