# argo_2.dwd_algo_material_recommend_abnormal_flag_df

## 来源任务
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_recommend_abnormal_flag_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `recommend_diff` | `STRING` | 近期算法和门店订货偏差值 |
| `shop_id` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
