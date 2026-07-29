# alg_prd.ads_dish_material_de_time_di

## 来源任务
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `stock_unit` | `STRING` | 库存单位名称 |
| `short_name` | `STRING` | 门店名称 |
| `dish_type_parent_code` | `STRING` | 物料类别编码 |
| `dish_type_parent_name` | `STRING` | 物料类别名称 |
| `leading_time` | `INT` | 交期时间 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据插入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
