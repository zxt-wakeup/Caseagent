# argo_2.dws_chain_scm_material_record_df

## 来源任务
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dws_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | data_id |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_unit_name` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `material_replace_code` | `STRING` | 物料集编码 |
| `busi_date` | `STRING` | 业务日期 |
| `change_type` | `STRING` | 变化类型 |
| `change_amount` | `DOUBLE` | 数量 |
| `is_type` | `STRING` | 1非替换物料集2物料集3本物料 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
