# quota_use

## 业务含义

配额链路中的门店额度。在物料配额表中作为分摊基础，在门店额度表中作为月度总费用。

## 关键链路

- `ads_argo_material_quota_mi.sql`：计算门店配额并向物料分摊。
- `ads_argo_store_quota_df.sql`：作为门店月度总额度。

## 排查边界

需区分金额额度和物料数量，不得与 `quota_total` 直接比较。

