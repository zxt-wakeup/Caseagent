# argo_2.dwd_algo_recommend_learning_about_humanity_df

## 来源任务
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料code |
| `material_name` | `STRING` | 物料名称 |
| `material_group_id` | `STRING` | 物料集编码 |
| `parent_category_name` | `STRING` | 分类名称 |
| `turn_day` | `STRING` | 门店平均周转 |
| `recommend_turn_day` | `STRING` | 算法平均周转 |
| `turn_diff` | `STRING` | 周转差异 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
