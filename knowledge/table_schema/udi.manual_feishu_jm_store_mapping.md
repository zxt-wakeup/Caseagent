# udi.manual_feishu_jm_store_mapping

## 来源任务
- `knowledge/code/ads_algo_gyl_base_organization_day_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_old_code` | `STRING` | 老店编码 |
| `store_old_name` | `STRING` | 老店名称 |
| `store_new_code` | `STRING` | 新店编码 |
| `store_new_name` | `STRING` | 新店名称 |
| `is_use` | `STRING` | 是否生效 |
| `use_date` | `STRING` | 数据生效时间 |
| `lose_date` | `STRING` | 失效时间 |
| `store_new_attribute` | `STRING` | 新店属性 |
| `sap_new_code` | `STRING` | 新sapcode |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| 无 |  |  |
