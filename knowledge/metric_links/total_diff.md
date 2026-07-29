# total_diff

## 业务含义

盘点告警中的总差异量，由盘亏绝对值与盘盈绝对值相加。

## 关键链路

- `ads_jxc_inventory_alarm_df.sql`
- `ads_jxc_inventory_alarm_df_v2.sql`
- `ads_jxc_inventory_alarm_df_v3.sql`

## 排查边界

该值反映差异规模但不保留方向；根因排查需分别查看盘亏和盘盈。

