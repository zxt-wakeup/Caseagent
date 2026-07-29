# argo_2.ads_algo_material_avg_dailysales_fix_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_imfor_df.sql`
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | pos门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `avg_dailysales_7` | `DOUBLE` | 七日均销 |
| `material_unit` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `version` | `BIGINT` | 版本 |
| `avg_hight_dailysales` | `DOUBLE` | 高峰销量 |
| `avg_low_dailysales` | `DOUBLE` | 低峰销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
