# argo_2.ads_mutton_order_plan_di

## 来源任务
- `knowledge/code/ads_mutton_order_plan_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | POS门店编码 |
| `customer_code` | `STRING` | 客户编码 |
| `biz_date` | `STRING` | 订货日期 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `source_code` | `STRING` | 供应链商品编码 |
| `forecast_qty_raw` | `DOUBLE` | 贡献到该物料的原始菜品预测份数 |
| `forecast_qty_corr` | `DOUBLE` | 贡献到该物料的沽清修正后菜品预测份数 |
| `raw_demand_kg` | `DOUBLE` | 原始预测换算后的物料需求kg |
| `corr_demand_kg` | `DOUBLE` | 沽清修正后物料需求kg |
| `total_cap_kg` | `DOUBLE` | 原始物料级上限kg |
| `total_corr_cap_kg` | `DOUBLE` | 沽清修正后物料级上限kg |
| `final_order_kg` | `DOUBLE` | 最终订货量(基本单位kg) |
| `final_order_open_unit` | `DOUBLE` | 最终订货量(开货单位) |
| `sellout_factor` | `DOUBLE` | 沽清修正倍数 |
| `sellout_risk_score` | `DOUBLE` | 沽清风险系数 |
| `peak_day_type` | `STRING` | 高低峰类型 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位名称 |
| `order_unit_code` | `STRING` | 开货单位编码 |
| `order_unit_name` | `STRING` | 开货单位名称 |
| `rule_version` | `STRING` | 规则版本 |
| `etl_time` | `DATETIME` | 数据时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
