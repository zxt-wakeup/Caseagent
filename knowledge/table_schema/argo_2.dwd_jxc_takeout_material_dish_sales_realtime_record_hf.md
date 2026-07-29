# argo_2.dwd_jxc_takeout_material_dish_sales_realtime_record_hf

## 来源任务
- `knowledge/code/dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df.sql`
- `knowledge/code/dwd_jxc_takeout_material_dish_sales_realtime_record_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 库存流水ID |
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `shop_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_unit` | `STRING` | 物料单位 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `change_type` | `STRING` | 变更类型 |
| `change_type_name` | `STRING` | 变更类型名称 |
| `change_amount` | `DOUBLE` | 变更数量 |
| `change_time` | `DATETIME` | 变更时间 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 变更时间 |
| `platform` | `STRING` | 单据平台 |
| `dish_info` | `STRING` | 菜品规格及信息 |
| `dish_num` | `DOUBLE` | 菜品数量 |
| `dish_id` | `STRING` | 中台使用；pro_dish_list_detail表中的dish_id |
| `dish_bom_detail_id` | `STRING` | bom物料详情的主键id |
| `busi_date` | `STRING` | 业务日期 |
| `source_hs` | `STRING` | 源表小时分区 |
| `ds` | `STRING` | 小时分区，yyyymmddhh |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 小时分区，yyyymmddhh |
