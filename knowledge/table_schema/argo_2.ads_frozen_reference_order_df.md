# argo_2.ads_frozen_reference_order_df

## 来源任务
- `knowledge/code/ads_frozen_reference_order_df.sql`
- `knowledge/code/ads_frozen_under_logic_order_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `store_code` | `STRING` | 门店编码 |
| `date1` | `STRING` | 日期 |
| `t_one_refer_order` | `STRING` | 日期对应参考订货 |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
