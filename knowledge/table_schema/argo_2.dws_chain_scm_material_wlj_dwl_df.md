# argo_2.dws_chain_scm_material_wlj_dwl_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_imfor_df.sql`
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/ads_frozen_reference_order_df.sql`
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `set_low_goods_arrived` | `DOUBLE` | 物料集低峰到货 |
| `set_tall_goods_arrived` | `DOUBLE` | 物料集高峰到货 |
| `one_low_goods_arrived` | `DOUBLE` | 单物料低峰到货 |
| `one_tall_goods_arrived` | `DOUBLE` | 单物料高峰到货 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
