# argo_2.ads_argo_realtime_inventory_ontheway_hf

## 来源任务
- `knowledge/code/ads_argo_realtime_inventory_ontheway_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | pos门店id |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `available_stock` | `DOUBLE` | 可用库存(基本单位) |
| `today_onthewaynum` | `DOUBLE` | 今日在途 |
| `future_onthewaynum` | `DOUBLE` | 未来在途 |
| `real_onthewaynum` | `DOUBLE` | 实时在途 |
| `material_unit_name` | `STRING` | 基本单位名称 |
| `material_unit_code` | `STRING` | 基本单位code |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
