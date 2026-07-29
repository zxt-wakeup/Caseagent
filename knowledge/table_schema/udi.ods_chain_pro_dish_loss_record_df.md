# udi.ods_chain_pro_dish_loss_record_df

## 来源任务
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_jxc_bom_base_data_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`
- `knowledge/code/dws_jxc_dish_material_sales_deviation_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | 门店ID |
| `dish_code` | `STRING` | 菜品编码 |
| `material_code` | `STRING` | 物料号 |
| `material_name` | `STRING` | 物料名称 |
| `before_review_data` | `STRING` | 复核前的差异 |
| `after_review_data` | `STRING` | 复核后的差异 |
| `loss_rate` | `STRING` | 损耗率 |
| `receive_loss` | `STRING` | 收货损耗 |
| `process_loss` | `STRING` | 加工损耗 |
| `production_loss` | `STRING` | 出品损耗 |
| `loss_reason` | `STRING` | 差异原因 |
| `dr` | `STRING` | 是否删除，Y=已删除，N=未删除 |
| `created_by` | `STRING` | 创建人 |
| `created_time` | `DATETIME` | 创建时间 |
| `updated_by` | `STRING` | 更新人的工号=staffNo |
| `updated_time` | `DATETIME` | 更新时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
