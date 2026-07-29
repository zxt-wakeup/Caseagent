# quota_total

## 业务含义

物料配额总量，由物料额度金额结合可用价格换算并取整。

## 关键链路

- `ads_argo_material_quota_mi.sql`：输出物料配额总量。
- `de_feishu_push_material_quota_df.py`：读取配额结果用于展示。

## 排查边界

先确认价格单位和物料单位，再判断配额数量是否异常；金额配额本身不能直接替代数量。

