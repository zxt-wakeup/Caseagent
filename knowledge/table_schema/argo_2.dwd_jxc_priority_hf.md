# argo_2.dwd_jxc_priority_hf

## 来源任务
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `materia_relate_id` | `STRING` | 物料关系id |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
