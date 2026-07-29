# argo_2.dwd_jxc_consumables_strategy_deal_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `category_id` | `STRING` | 类目id |
| `category_level1` | `STRING` | 策略一级分支 |
| `category_level2` | `STRING` | 策略二级分支 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
