# argo_2.ads_argo_intel_ratio_df

## 来源任务
- `knowledge/code/ads_argo_all_summary_df.sql`
- `knowledge/code/ads_argo_intel_ratio_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `all_open_count` | `DOUBLE` | 总开货记录数 |
| `intel_count` | `DOUBLE` | 智能开货记录数 |
| `no_intel_count` | `DOUBLE` | 非智能开货记录数 |
| `intel_count_ratio` | `DOUBLE` | 智能开货记录占比 |
| `no_intel_count_ratio` | `DOUBLE` | 非智能开货记录占比 |
| `mid_accept_ratio` | `DOUBLE` | 智能开货采纳率 |
| `intel_ratio` | `DOUBLE` | 自动化率 |
| `alldata_unintal` | `DOUBLE` | 整体未采纳率 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
