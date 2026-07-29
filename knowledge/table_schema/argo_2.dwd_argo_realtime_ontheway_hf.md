# argo_2.dwd_argo_realtime_ontheway_hf

## 来源任务
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`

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
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
