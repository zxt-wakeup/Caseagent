# udi.ods_feishu_manual_zjz_join_ts_df

## 来源任务
- `knowledge/code/ads_algo_kry_120days_bill_df.sql`
- `knowledge/code/ads_trd_krywm_store_bill_details_df.sql`
- `knowledge/code/ads_trd_krywm_store_bill_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `kry_id` | `STRING` | 客如云门店ID |
| `kry_name` | `STRING` | 客如云门店名称 |
| `zjz_store_name` | `STRING` | 自建站门店 |
| `ts_store_code` | `STRING` | 堂食门店编码 |
| `ts_store_name` | `STRING` | 自建站合并到哪个堂食门店 |
| `start_date` | `STRING` | 生效日期（包含当天） |
| `end_date` | `STRING` | 失效日期（包含当天） |
| `business_type` | `STRING` | 业务类型 |
| `remark` | `STRING` | 备注 |
| `etl_date` | `STRING` | 数据上传日期 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `ds` | `STRING` | 分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区 |
