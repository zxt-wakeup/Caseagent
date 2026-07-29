# argo_2.ads_trd_krywm_store_bill_df

## 来源任务
- `knowledge/code/ads_trd_krywm_store_bill_df.sql`
- `knowledge/code/ads_wm_store_qty_min_max_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_time` | `STRING` | 业务日期 |
| `wm_store_name` | `STRING` | 外卖门店名称 |
| `store_name` | `STRING` | 堂食门店名称 |
| `store_code` | `STRING` | 堂食门店编码 |
| `busi_type` | `STRING` | 业务类型 |
| `income_tax` | `STRING` | 业务收入金额含税 |
| `order_num` | `STRING` | 业务订单量 |
| `income_tax_all` | `STRING` | 全天外卖总收入金额含税 |
| `order_num_all` | `STRING` | 全天外卖订单量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
