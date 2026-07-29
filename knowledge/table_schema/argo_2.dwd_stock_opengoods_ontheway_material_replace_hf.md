# argo_2.dwd_stock_opengoods_ontheway_material_replace_hf

## 来源任务
- `knowledge/code/ads_argo_realtime_inventory_ontheway_hf.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_stock_opengoods_ontheway_material_replace_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | pos门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `onthewaydate` | `DATETIME` | 交货日期 |
| `onthewaynum` | `DOUBLE` | 实时在途数量(基本单位) |
| `onthewaynum_signfor` | `DOUBLE` | 快照库存后签收数量(基本单位) |
| `onthewayunit` | `STRING` | 基本单位名称 |
| `onthewayunitcode` | `STRING` | 基本单位code |
| `material_group_id` | `STRING` | 物料集ID |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
