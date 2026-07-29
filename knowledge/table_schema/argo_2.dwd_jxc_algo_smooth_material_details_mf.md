<!-- generated-from-code-ddl -->
# `argo_2.dwd_jxc_algo_smooth_material_details_mf`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/case__2.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `is_smooth` | `STRING` | 是否平滑订货 |
| `smooth_num` | `FLOAT` | 平滑数量 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
