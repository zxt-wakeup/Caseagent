<!-- generated-from-code-ddl -->
# `alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/王晓阳_2026_06_01_16_05_51.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dish_code` | `STRING` |  |
| `dish_id` | `STRING` |  |
| `dish_name` | `STRING` |  |
| `dish_show_name` | `STRING` |  |
| `dish_type` | `STRING` |  |
| `dish_type_parent_code` | `STRING` |  |
| `dish_type_parent_name` | `STRING` |  |
| `dish_type_children_code` | `STRING` |  |
| `dish_type_children_name` | `STRING` |  |
| `standard_id` | `STRING` |  |
| `standard_code` | `STRING` |  |
| `standard_name` | `STRING` |  |
| `unit_name` | `STRING` |  |
| `introduction` | `STRING` |  |
| `dish_price` | `DECIMAL(38,18)` |  |
| `consumption_rate` | `STRING` |  |
| `print_type` | `STRING` |  |
| `category_id_list` | `STRING` |  |
| `category_name_list` | `STRING` |  |
| `store_code_list` | `STRING` |  |
| `store_name_list` | `STRING` |  |
| `store_cnt` | `BIGINT` |  |
| `image_id` | `BIGINT` |  |
| `image_bus_id` | `BIGINT` |  |
| `dish_relate_id` | `STRING` |  |
| `image_path_middle_list` | `STRING` |  |
| `image_cnt` | `BIGINT` |  |
| `feature_text` | `STRING` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
