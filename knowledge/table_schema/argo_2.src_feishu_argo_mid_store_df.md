# argo_2.src_feishu_argo_mid_store_df

## 来源任务
- `knowledge/code/ads_acceptance_rate_warning_df.sql`
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`
- `knowledge/code/ads_argo_expired_amount_df.sql`
- `knowledge/code/ads_argo_guqing_ratio_df.sql`
- `knowledge/code/ads_argo_intel_ratio_df.sql`
- `knowledge/code/ads_argo_material_cover_df.sql`
- `knowledge/code/ads_argo_opengoods_accept_ratio_df.sql`
- `knowledge/code/ads_argo_return_ratio_df.sql`
- `knowledge/code/ads_argo_turnove_days_df.sql`
- `knowledge/code/ads_forecast_dish_sale_monitor_df.sql`
- `knowledge/code/ads_forecast_table_monitor_df.sql`
- `knowledge/code/ads_gq_rate_monitor_df.sql`
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_main_df.sql`
- `knowledge/code/src_feishu_argo_mid_store_df.py`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `city` | `STRING` | 城市 |
| `store_name` | `STRING` | 门店名称 |
| `mid_operation` | `STRING` | 中台运营 |
| `promo_batch` | `STRING` | 推广批次 |
| `take_date` | `STRING` | 接管日期 |
| `flag` | `STRING` | 本次统计 |
| `remark` | `STRING` | 备注 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
