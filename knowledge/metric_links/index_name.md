# index_name

## 业务含义

供应链监控摘要中的指标名称，用于区分桌数预测、菜品预测、沽清率、周转、采纳率、库存可信度和短保品端到端预测等专项。

## 关键链路

- `ads_supply_chain_monitor_summary_df.sql`：在各专项 `UNION ALL` 分支中赋值。
- `de_feishu_supply_monitor_df.py`：用于组织监控展示。

## 排查边界

该字段是监控路由标签，不是根因字段；命中后应进入对应专项任务。

