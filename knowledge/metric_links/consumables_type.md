# consumables_type

## 业务含义

客户商品关系筛选中使用的消耗品策略类型，来源于推荐核查结果的订货方式。

## 关键链路

- `ads_scm_customer_product_consumables_rel_df.sql`：从 `order_type` 映射，并限定消耗品策略相关取值。
- `ads_algo_material_recommend_check_df.sql`：提供订货方式结果。

## 排查边界

该字段是策略结果标签；若标签异常，应继续追推荐策略和消耗品配置。

