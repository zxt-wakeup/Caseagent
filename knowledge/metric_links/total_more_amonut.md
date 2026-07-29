# total_more_amonut

## 业务含义

盘点告警任务汇总的盘盈差异量。字段名沿用代码中的 `amonut` 拼写。

## 关键链路

- `ads_jxc_inventory_alarm_df.sql`
- `ads_jxc_inventory_alarm_df_v2.sql`
- `ads_jxc_inventory_alarm_df_v3.sql`

## 排查边界

先核对原始盘点差异、物料单位和聚合范围；不能仅凭盘盈汇总确认操作原因。

