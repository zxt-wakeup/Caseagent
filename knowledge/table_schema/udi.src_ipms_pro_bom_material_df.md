# udi.src_ipms_pro_bom_material_df

## 来源任务
- `knowledge/code/ads_open_dish_off_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_material_relate_priority_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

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
| `deduct_id` | `BIGINT` | 口味类型 1,更换物料扣减,2.新增物料扣减 3.原有物料扣减 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
