# udi.ods_caiwu_t006a_df

## 来源任务
- `knowledge/code/dwd_algo_material_avg_dailysales_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mandt` | `STRING` | 集团 |
| `spras` | `STRING` | 语言代码 |
| `msehi` | `STRING` | 度量单位 |
| `mseh3` | `STRING` | 商业格式中外部计量单位的3-字符) |
| `mseh6` | `STRING` | 技术格式中的外部计量单位(6-字符) |
| `mseht` | `STRING` | 度量单位文本(最多10个字符) |
| `msehl` | `STRING` | 度量单位文本(最多30个字符） |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `DATETIME` | 数据接入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
