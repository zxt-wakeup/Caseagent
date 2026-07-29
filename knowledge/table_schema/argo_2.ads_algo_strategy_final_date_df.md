# argo_2.ads_algo_strategy_final_date_df

## 来源任务
- `knowledge/code/ads_algo_strategy_final_date_df.sql`
- `knowledge/code/ads_frozen_under_logic_order_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 物料名称 |
| `material_code` | `STRING` |  |
| `work_time` | `DOUBLE` |  |
| `day_nums` | `STRING` |  |
| `is_deal_busi_day` | `STRING` |  |
| `leading_time` | `DOUBLE` |  |
| `business_type` | `STRING` |  |
| `final_date` | `STRING` | 实际可用日 |
| `zs_flag` | `STRING` | 是否直送 |
| `cutoff_flag` | `INT` | 早截单标签，1:早截单 |
| `parent_category_name` | `STRING` | 一级类目名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
