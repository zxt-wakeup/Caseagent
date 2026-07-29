# argo_2.dws_jxc_algo_smooth_order_kg_df

## 来源任务
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `shipment_unit_code` | `STRING` | 开货单位（如KG/L） |
| `shipment_unit_name` | `STRING` | 开货单位名称（如件/箱/升） |
| `recommend_shipment_qty` | `DOUBLE` | 今日推荐开货量（原始单位） |
| `recommend_shipment_kg` | `DOUBLE` | 今日推荐开货量转kg |
| `shipment_unit_2kg` | `DOUBLE` | 开货单位转千克系数（1原始单位=多少kg） |
| `all_recommend_shipment_kg` | `DOUBLE` | 门店今日开货总kg(包含非智能开货) |
| `material_smooth_priority` | `BIGINT` | 物料平滑优先级（数字越小优先级越高） |
| `is_open_material` | `STRING` | 是否是智能开货物料 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
