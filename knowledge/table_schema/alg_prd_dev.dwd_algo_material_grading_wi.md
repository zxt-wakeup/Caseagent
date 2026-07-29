<!-- generated-from-code-ddl -->
# `alg_prd_dev.dwd_algo_material_grading_wi`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/孙文润_2023_02_13_14_02_46.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `parent_category_id` | `STRING` | 物料父类编码 |
| `shop_id` | `STRING` | POS门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `sale_quantity` | `DOUBLE` | 物料销量 |
| `qty_sum` | `DOUBLE` | 物料累加 |
| `qty_total` | `DOUBLE` | 物料大类总销量 |
| `qty_tag` | `DOUBLE` | 累加占大类销量比例 |
| `is_abc` | `STRING` | ABC品(6/3/1) |
| `material_unit` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `etl_date` | `STRING` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ws` | `STRING` |  |
