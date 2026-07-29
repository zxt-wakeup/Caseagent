# argo_2.dwd_chain_scm_material_record_not_inventory_df

## 来源任务
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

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
| `change_time` | `STRING` | 变更时间 |
| `busi_date` | `STRING` | 业务日期 |
| `change_type` | `STRING` | 变化类型 |
| `change_amount` | `DOUBLE` | 数量 |
| `old_amount` | `DOUBLE` | 变更前数量 |
| `new_amount` | `DOUBLE` | 变更后数量 |
| `change_time_old1` | `STRING` | 最近第一次盘点时间 |
| `change_time_old2` | `STRING` | 最近第二次盘点时间 |
| `lg` | `STRING` | 策略类型 |
| `ds` | `STRING` |  |
| `type` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
