# argo_2.ads_argo_mid_store_task_abnormal_details_df

## 来源任务
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `create_time` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `unfinish_task` | `STRING` | 盘点任务未完成数量 |
| `unfinish_task_deduct` | `DOUBLE` | 未完成任务扣分 |
| `data_real` | `STRING` | 数据真实性是否达标 |
| `data_real_deduct` | `DOUBLE` | 数据真实性扣分 |
| `discard_num` | `DOUBLE` | 废弃未完成次数 |
| `collect_num` | `DOUBLE` | 领用未完成次数 |
| `timeliness_num` | `DOUBLE` | 领用/废弃未完成总次数 |
| `timeliness_score` | `DOUBLE` | 领用/废弃未完成及时性扣除分数 |
| `deduct_score` | `DOUBLE` | 总扣分 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
