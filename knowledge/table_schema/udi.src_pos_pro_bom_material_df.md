# udi.src_pos_pro_bom_material_df

## 来源任务
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `relate_id` | `STRING` |  |
| `bom_relate_id` | `STRING` | bom关系id |
| `material_name` | `STRING` | 物料集名称 |
| `material_code` | `STRING` |  |
| `updated_name` | `STRING` | 更新人 |
| `updated_time` | `DATETIME` | 更新时间 |
| `updated_code` | `STRING` | 更新人编码 |
| `dr` | `STRING` | 删除标识 |
| `change_status` | `STRING` | 此字段暂时弃用 |
| `channel_code` | `STRING` | 业务渠道 |
| `taste_relate_id` | `STRING` | 关联口味 |
| `bom_material_type` | `BIGINT` | 物料集类型 |
| `deduct_id` | `BIGINT` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
