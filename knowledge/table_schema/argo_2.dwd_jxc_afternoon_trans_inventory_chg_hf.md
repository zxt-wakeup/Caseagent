# argo_2.dwd_jxc_afternoon_trans_inventory_chg_hf

## 来源任务
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | POS门店编码 |
| `shopname` | `STRING` | 门店名称 |
| `material_group_id` | `STRING` | 物料组ID |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `sap_unit_name` | `STRING` | SAP单位名称 |
| `sap_unit_code` | `STRING` | SAP单位编码 |
| `onthewaynum_decrease` | `DOUBLE` | 11点至当前时间在途减少数量 |
| `onthewaynum_increase` | `DOUBLE` | 11点至当前时间在途增加数量 |
| `ds` | `STRING` | 日期分区（yyyymmddhh格式） |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区（yyyymmddhh格式） |
