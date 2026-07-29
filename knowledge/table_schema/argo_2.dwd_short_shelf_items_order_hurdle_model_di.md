# argo_2.dwd_short_shelf_items_order_hurdle_model_di

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `calc_date` | `STRING` | 计算日 |
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | pos门店id(主键) |
| `material_code` | `STRING` | 物料编码 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位 |
| `predict_order` | `DOUBLE` | 模型预测订货量 |
| `p_nonzero` | `DOUBLE` | 一阶段当天订货概率 |
| `mu_positive` | `DOUBLE` | 二阶段预计订货量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
