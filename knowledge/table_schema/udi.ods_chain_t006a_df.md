# udi.ods_chain_t006a_df

## 来源任务
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mandt` | `STRING` | 集团 |
| `spras` | `STRING` | 语言代码 |
| `msehi` | `STRING` | 度量单位 |
| `mseh3` | `STRING` | 商业格式中外部计量单位的3-字符) |
| `mseh6` | `STRING` | 技术格式中的外部计量单位(6-字符) |
| `mseht` | `STRING` | 度量单位文本(最多10个字符) |
| `msehl` | `STRING` | 度量单位文本(最多30个字符) |
| `etl_flag` | `STRING` |  |
| `etl_date` | `STRING` |  |
| `etl_time` | `DATETIME` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
