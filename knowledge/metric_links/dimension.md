# dimension

## 业务含义

监控统计粒度，当前供应链汇总常见为门店、门店加菜品、门店加物料等维度。

## 关键链路

- `ads_supply_chain_index_monitor_df.sql`
- `ads_supply_chain_monitor_summary_df.sql`
- `ads_gq_rate_monitor_df.sql`
- `ads_turnover_monitor_df.sql`

## 排查边界

比较异常数量前必须保持维度一致；不同维度的 `rows`、`bad_rows` 和 `warning` 不可直接横向相加。

