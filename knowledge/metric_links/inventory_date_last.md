# inventory_date_last

## 业务含义

门店物料在指定业务日内最后一次盘点时间。

## 关键链路

- `ads_jxc_inventory_alarm_df.sql`
- `ads_jxc_inventory_alarm_df_v2.sql`
- `ads_jxc_inventory_alarm_df_v3.sql`

## 排查边界

该时间用于选择最终盘点行并与收货时间比较；必须核对业务日切分，不能只按自然日理解。

