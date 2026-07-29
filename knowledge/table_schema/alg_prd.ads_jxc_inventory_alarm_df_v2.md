# alg_prd.ads_jxc_inventory_alarm_df_v2

## 来源任务
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 业务日期 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `manager_fmy_name` | `STRING` | 家族长 |
| `manager_region_name` | `STRING` | 大区经理 |
| `material_type` | `STRING` | 盘点物料分类 |
| `material_code` | `STRING` | 盘点物料编码 |
| `material_name` | `STRING` | 盘点物料名称 |
| `inventory_date_last` | `STRING` | 最晚盘点时间 |
| `sorting_inventory` | `DOUBLE` | 最晚盘点库存 |
| `total_less_amonut` | `DOUBLE` | 盘亏差异 |
| `total_more_amonut` | `DOUBLE` | 盘盈差异 |
| `total_diff` | `DOUBLE` | 盘差差异 |
| `store_status_code` | `STRING` | 门店营业状态 |
| `city_name` | `STRING` | 城市名称 |
| `if_case` | `STRING` | 是否盘点早于收货 |
| `warehouse` | `STRING` | 仓 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
