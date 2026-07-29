# argo_2.dwd_algo_material_relate_order_status_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_relate_order_status_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `bp_material_code` | `STRING` | 本品物料编码 |
| `type_1` | `STRING` | 替换物料正常开货状态 |
| `type_2` | `STRING` | 替换物料未正常开货状态 |
| `type_3` | `STRING` | 替换物料未开货状态 |
| `data_status` | `STRING` | 总结替换物料开货状态 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
