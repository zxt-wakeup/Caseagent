# bad_rows

## 业务含义

指定日期和对象维度下 `warning` 的汇总值，用于展示异常行数。

## 关键链路

- `ads_supply_chain_index_monitor_df.sql`：通过 `SUM(warning)` 计算。
- `ads_supply_chain_monitor_summary_df.sql`：进一步形成近 30 天、7 天和 3 天摘要。

## 排查边界

该值受监控明细粒度影响，不能直接解释为异常门店数或异常物料数；需同时核对 `dimension` 和明细去重粒度。

