# argo_2.src_algo_material_forecast_std_cv_data_df

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/src_algo_material_forecast_std_cv_data_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `parent_category_name` | `STRING` | 分类编码 |
| `forecast_level` | `STRING` | 分段 |
| `upper_limit_cv` | `STRING` | 封顶系数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
