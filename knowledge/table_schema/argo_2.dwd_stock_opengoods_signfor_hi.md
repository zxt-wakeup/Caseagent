# argo_2.dwd_stock_opengoods_signfor_hi

## 来源任务
- `knowledge/code/dwd_stock_opengoods_ontheway_material_replace_hf.sql`
- `knowledge/code/dwd_stock_opengoods_signfor_hi.sql`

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
| `currentdate` | `DATETIME` | 当前时间 |
| `version` | `STRING` | 版本号 |
| `etl_time` | `DATETIME` | 数据时间 |
| `parent_category_name` | `STRING` | 分类 |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
