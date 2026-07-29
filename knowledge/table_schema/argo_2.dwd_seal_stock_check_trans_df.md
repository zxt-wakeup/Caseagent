# argo_2.dwd_seal_stock_check_trans_df

## 来源任务
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_seal_stock_check_trans_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 唯一主键 |
| `check_id` | `BIGINT` | 核查ID |
| `business_type` | `STRING` | 是否直送 |
| `source_code` | `STRING` | 蜀海SKU |
| `version` | `STRING` | 版本号 |
| `status` | `BIGINT` | 数据状态 0:无问题、1:缺少上游必要数据、2:没算出来，但是是正常的、3:缺上游入参但是不影响计算 |
| `check_status` | `BIGINT` | 核查状态 0:待核查、2:已核查 |
| `recommendnum1` | `DECIMAL(38,18)` | 推荐数量 |
| `recommendunit` | `STRING` | 推荐单位 |
| `deliver_date` | `STRING` | 预计交货日期 |
| `turnover_days` | `DECIMAL(38,18)` | 周转天数 |
| `business_version` | `BIGINT` | 版本类型 1：VERSION_1（开货工作台），2：VERSION_2（核查工作台） |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
