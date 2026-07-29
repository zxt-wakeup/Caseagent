# argo_2.src_algo_material_min_quantity_df

## 来源任务
- `knowledge/code/dwd_strategy_inputdata_yy_feishu_remake_hf.sql`
- `knowledge/code/src_algo_material_min_quantity_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `supplier` | `STRING` | 供应商 |
| `material_code` | `STRING` | 物料code |
| `sourcecode` | `STRING` | sourceCode |
| `min_quantity` | `DOUBLE` | 起订量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
