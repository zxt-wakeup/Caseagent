# argo_2.src_feishu_argo_material_type_df

## 来源任务
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/src_feishu_argo_material_type_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `parent_category_name` | `STRING` | 一级分类 |
| `category_name` | `STRING` | 二级分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `group_name` | `STRING` | 替换物料集 |
| `main_use` | `STRING` | 主要用途 |
| `other_use` | `STRING` | 其他用途或说明 |
| `recommend_type` | `STRING` | 推荐方式 |
| `strategy` | `STRING` | 存储方式 |
| `use_flag` | `STRING` | 关联指标 |
| `business` | `STRING` | 业务类型 |
| `is_waste` | `STRING` | 是否消耗品 |
| `remark` | `STRING` | 备注 |
| `is_cover` | `STRING` | 是否可覆盖 |
| `uncover_type` | `STRING` | 不可覆盖类型 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
