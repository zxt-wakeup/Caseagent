# argo_2.src_jxc_algo_mid_material_detail_df

## 来源任务
- `knowledge/code/dwd_jxc_algo_smooth_material_ai_result_mf.py`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`
- `knowledge/code/src_jxc_algo_mid_material_detail_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `first_level_name` | `STRING` | 一级分类名称 |
| `second_level_name` | `STRING` | 二级分类名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `replace_material_group` | `STRING` | 替换物料集 |
| `main_usage` | `STRING` | 主要用途 |
| `other_usage` | `STRING` | 其他用途 |
| `recommend_type` | `STRING` | 推荐方式 |
| `strategy` | `STRING` | 策略 |
| `related_metric` | `STRING` | 关联指标 |
| `business_type` | `STRING` | 业务类型 |
| `remark` | `STRING` | 备注 |
| `update_time` | `STRING` | 更新日期 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
