# remaining_fee

## 业务含义

门店配额减去已使用金额后的剩余额度。

## 关键链路

- `ads_argo_store_quota_df.sql`：以 `quota_use - used_fee` 计算。
- `de_feishu_push_material_quota_df.py`：用于门店额度展示。

## 排查边界

需核对统计月份、有效订单状态和订单金额范围。

