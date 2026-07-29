# argo_2.dwd_stock_goods_ontheway_snapshot_hf

## 来源任务
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`
- `knowledge/code/dwd_stock_opengoods_ontheway_material_replace_hf.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `sap_code` | `STRING` | sap门店编码 |
| `short_name` | `STRING` | 门店简称 |
| `customer_code` | `STRING` | 客户编码 |
| `store_code` | `STRING` | 门店编码 |
| `shopname` | `STRING` | 门店名称 |
| `shopid` | `STRING` | pos门店id |
| `material_code` | `STRING` | SAP 商品编码 |
| `material_name` | `STRING` | 物料名称 |
| `onthewaydate` | `DATETIME` | 交货日期 |
| `onthewaynum` | `DOUBLE` | 实发数量(基本单位) |
| `onthewayunitcode` | `STRING` | 基本单位code |
| `onthewayunit` | `STRING` | 基本单位名称 |
| `order_codes` | `STRING` |  |
| `open_bill_id` | `STRING` | 采购单编号 |
| `consignment_order_id` | `STRING` | 交货单id |
| `ds` | `STRING` | 日期 |
| `hh` | `STRING` | 小时 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
| `hh` | `STRING` | 小时 |
