# alg_prd.ads_jxc_scm_open_new_cycle_configuration_df

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店编码 |
| `cycle_type` | `STRING` | 周期类型（开货频率） 日:day 周:week 月:month |
| `time_interval` | `STRING` | 间隔 |
| `no_open_date_type` | `STRING` | 不开货日期类型 1：重复日期 2：固定日期 |
| `no_open_date` | `STRING` | 不开货日期 （重复日期或者固定时间段） |
| `material_code` | `STRING` | 物料编码 |
| `weight` | `STRING` | 来源1:店物料2:店分类3:店 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
