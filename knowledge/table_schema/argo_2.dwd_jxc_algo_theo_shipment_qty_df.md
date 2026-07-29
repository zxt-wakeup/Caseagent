# argo_2.dwd_jxc_algo_theo_shipment_qty_df

## 来源任务
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `calc_date` | `STRING` | 日期（yyyymmdd格式） |
| `theo_shipment_qty` | `DOUBLE` | 理论开货量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
