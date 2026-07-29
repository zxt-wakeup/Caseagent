# fee_usage_rate

## 业务含义

门店已用配额金额占总配额的比例。

## 关键链路

- `ads_argo_store_quota_df.sql`：以已用金额除以 `quota_use` 计算。
- `de_feishu_push_material_quota_df.py`：用于配额使用率展示。

## 排查边界

总配额为零或为空时需单独检查，且比例对应金额口径，不代表物料数量使用率。

