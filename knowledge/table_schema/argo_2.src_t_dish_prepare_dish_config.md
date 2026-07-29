# argo_2.src_t_dish_prepare_dish_config

## 来源任务
- `knowledge/code/ads_argo_prepare_dish_hour_df.sql`
- `knowledge/code/src_t_dish_prepare_dish_config.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增主键 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称快照 |
| `dish_short_code` | `STRING` | 菜品短编码/菜品唯一业务编码 |
| `dish_name` | `STRING` | 菜品名称快照 |
| `dish_spec` | `STRING` | 菜品规格快照，如份、半份 |
| `backend_category_lv1` | `STRING` | 后端一级分类快照，如荤菜、素菜、其他 |
| `backend_category_lv2` | `STRING` | 后端二级分类快照，如毛肚类、叶菜类、套餐 |
| `prepare_standard_seconds` | `DECIMAL(38,18)` | 备菜标准工时，单位秒，支持两位小数 |
| `shelf_life_hours` | `BIGINT` | 保质期，单位小时，0 表示无限期 |
| `process_difficulty` | `STRING` | 加工难度，高/中高/中/中低/低 |
| `stock_priority` | `STRING` | 备货优先级，高/中高/中/中低/低 |
| `group_role_code` | `STRING` | 关联小组岗位编码 |
| `group_role_name` | `STRING` | 关联小组岗位名称快照 |
| `window_can_prepare` | `BIGINT` | 上菜窗口是否可备，1-是，0-否 |
| `prepare_image_url` | `STRING` | 菜品标准备制图片 OSS 地址 |
| `last_import_batch_no` | `STRING` | 最近一次导入批次号 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `create_by` | `STRING` | 创建人 |
| `update_by` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
