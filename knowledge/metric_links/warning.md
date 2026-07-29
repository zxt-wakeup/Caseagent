# warning

## 业务含义

供应链专项监控的预警标记，通常以 `1` 表示命中预警、`0` 表示正常。不同监控任务的触发阈值并不相同，不能跨表直接复用口径。

## 关键链路

- `ads_forecast_table_monitor_df.sql`、`ads_forecast_dish_sale_monitor_df.sql`、`ads_gq_rate_monitor_df.sql`、`ads_turnover_monitor_df.sql`：产生专项预警。
- `ads_supply_chain_index_monitor_df.sql`：按对象维度汇总预警行。
- `ads_supply_chain_monitor_summary_df.sql`：按指标和时间窗口汇总。

## 排查边界

先确认 `index_name`、`dimension` 和对象键，再回到对应专项任务核验触发条件；`warning=1` 只代表命中规则，不是已确认根因。

