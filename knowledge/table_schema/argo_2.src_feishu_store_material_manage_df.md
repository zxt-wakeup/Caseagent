# argo_2.src_feishu_store_material_manage_df

## 来源任务
- `knowledge/code/ads_argo_expired_amount_df.sql`
- `knowledge/code/src_feishu_store_material_manage_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `create_time` | `STRING` | 创建时间 |
| `problem_type` | `STRING` | 问题分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料系统名称 |
| `expire_material_amount` | `DOUBLE` | 过期物料金额（元） |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
