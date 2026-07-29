# uds.ads_itm_sell_out_increase_di

## 来源任务
- `knowledge/code/ads_argo_guqing_ratio_df.sql`
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/ads_gq_rate_monitor_df.sql`
- `knowledge/code/ads_mutton_order_plan_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_di.sql`
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`
- `knowledge/code/dwd_jxc_dish_material_sell_out_df.sql`
- `knowledge/code/dwd_jxc_store_dish_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_dish_material_sellout_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `adb_time` | `STRING` | 分区字段 |
| `data_time` | `DATETIME` | 数据时间 |
| `id` | `STRING` | 主键 |
| `stand_store_id` | `STRING` | 标准门店id |
| `store_name` | `STRING` | 门店名称 |
| `prov_name` | `STRING` | 省份 |
| `city_name2` | `STRING` | 城市 |
| `buss_status_descr` | `STRING` | 营业状态 |
| `store_owner` | `STRING` | 店经理 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_type_name1` | `STRING` | 菜品大类 |
| `dish_type_name2` | `STRING` | 菜品小类 |
| `create_time` | `DATETIME` | 菜品沽清时间 |
| `cancle_time` | `DATETIME` | 取消沽清时间 |
| `employ_id` | `STRING` | 操作人id |
| `employ_name` | `STRING` | 操作人姓名 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `store_code` | `STRING` | 门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
