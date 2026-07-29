<!-- generated-from-code-ddl -->
# `argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/zhibiao.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `is_smooth_order` | `STRING` | 是否做过平滑订货 |
| `smooth_num` | `DOUBLE` | 平滑数量 |
| `judge_reason` | `STRING` | 判断原因 |
| `judge_dependency_data` | `STRING` | 判断依赖数据 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期 |
