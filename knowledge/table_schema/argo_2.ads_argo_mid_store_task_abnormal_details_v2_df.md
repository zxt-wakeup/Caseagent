# argo_2.ads_argo_mid_store_task_abnormal_details_v2_df

## 来源任务
- `knowledge/code/de_qbi_ads_argo_mid_store_task_abnormal_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `create_time` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `unfinish_task` | `STRING` | 盘点任务未完成数量 |
| `unfinish_task_deduct` | `DOUBLE` | 未完成任务扣分 |
| `discard_succ_num` | `DOUBLE` | 废弃未完成次数 |
| `collect_succ_num` | `DOUBLE` | 领用未完成次数 |
| `collect_discard_succ_score` | `DOUBLE` | 领用/废弃未完成扣除分数 |
| `information_succ_num` | `INT` | 情报任务未完成数量 |
| `information_score` | `DOUBLE` | 情报任务扣除分数 |
| `discard_num` | `INT` | 废弃不及时次数 |
| `collect_num` | `INT` | 领用不及时次数 |
| `timeliness_score` | `DOUBLE` | 领用/废弃不及时扣除分数 |
| `receive_late_num` | `INT` | 收货任务不及时次数 |
| `receive_late_score` | `DOUBLE` | 收货不及时扣除分数 |
| `deduct_score` | `DOUBLE` | 总扣分 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
