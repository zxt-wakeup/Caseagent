# argo_2.src_feishu_position_priority_df

## 来源任务
- `knowledge/code/ads_argo_position_schedule_suggest_df.sql`
- `knowledge/code/src_feishu_position_priority_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `priority` | `STRING` | 岗位优先级 |
| `position_code` | `STRING` | 岗位编码 |
| `position_name` | `STRING` | 小组岗位名称 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
