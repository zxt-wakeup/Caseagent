# udi.ods_chain_scm_white_shop_list_receive_df

## 来源任务
- `knowledge/code/ads_algo_gyl_base_organization_day_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_jxc_cutoff_material_deal_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_main_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/run_store1.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `customer_code` | `STRING` | 蜀海门店code |
| `shop_name` | `STRING` | 海底捞门店 |
| `area` | `STRING` | 区域 |
| `shop_id` | `STRING` | 门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
