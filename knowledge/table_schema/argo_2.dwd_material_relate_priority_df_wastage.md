# argo_2.dwd_material_relate_priority_df_wastage

## 来源任务
- `knowledge/code/ads_small_scm_should_inventory_bi_di.sql`
- `knowledge/code/dwd_material_relate_priority_df_wastage.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `pos_store_id` | `STRING` |  |
| `store_code` | `STRING` |  |
| `sap_store_id` | `STRING` |  |
| `store_name` | `STRING` | 门店名称 |
| `material_group_id` | `STRING` | 物料集编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `last_order_time` | `DATETIME` | 最后一次下单时间 |
| `grounding_time` | `DATETIME` | 上架时间 |
| `rn` | `STRING` | 物料订货优先级 |
| `sap_code_new` | `STRING` | 蜀海是否可开货 |
| `recommend_flag_new` | `STRING` | 是否配置可智能开货 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
