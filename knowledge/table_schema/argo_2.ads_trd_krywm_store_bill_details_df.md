# argo_2.ads_trd_krywm_store_bill_details_df

## 来源任务
- `knowledge/code/ads_trd_krywm_store_bill_details_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_consume_material_change_df.py`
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
| `create_time` | `STRING` | 下单时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
