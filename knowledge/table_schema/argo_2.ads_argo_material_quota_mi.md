# argo_2.ads_argo_material_quota_mi

## 来源任务
- `knowledge/code/ads_argo_material_quota_mi.sql`
- `knowledge/code/ads_argo_store_quota_df.sql`
- `knowledge/code/de_feishu_push_material_quota_df.py`
- `knowledge/code/dwd_jxc_order_store_material_price_backfill_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | id |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `store_price` | `DECIMAL(12,4)` | 门店最近开货价格 |
| `material_price` | `DECIMAL(12,4)` | 区域物料平均价格 |
| `material_use` | `DECIMAL(12,4)` | 门店物料配额金额 |
| `quota_use` | `DECIMAL(12,4)` | 门店配额 |
| `quota_total` | `DECIMAL(12,4)` | 物料配额总量 |
| `base_unit_code` | `STRING` | 物料基本单位编码 |
| `base_unit_name` | `STRING` | 物料基本单位名称 |
| `quota_cycle` | `STRING` | 配额周期 |
| `cycle_type` | `STRING` | 周期类型 |
| `cycle_start_date` | `DATE` | 周期开始日期 |
| `cycle_end_date` | `DATE` | 周期结束日期 |
| `status` | `INT` | 数据状态 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `ms` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` |  |
