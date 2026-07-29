# argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df

## 来源任务
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料编码 |
| `calc_date` | `STRING` | 计算日期 |
| `kg_theo_shipment` | `DOUBLE` | kg理论订货量 |
| `kg_unit_code` | `STRING` | kg单位编码 |
| `kg_unit_name` | `STRING` | kg单位名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
