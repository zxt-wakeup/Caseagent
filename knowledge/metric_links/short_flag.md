# short_flag

## 业务含义

客户商品关系筛选中的短保标记，当前代码按安全天数大于 0 且不超过 5 天标记为短保品。

## 关键链路

- `ads_scm_customer_product_shelflife_rel_df.sql`：根据 `safe_day` 赋值并筛选短保品。
- `dwd_strategy_inputdata_merge_hf.sql`：提供安全天数。

## 排查边界

该标记使用策略输入中的安全天数，不等同于批次实际剩余效期。

