<!-- generated-from-code-ddl -->
# `alg_prd_dev.ai_markting_auto_update_advertise_feature_mf`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/自动化更新数据.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mbr_id` | `STRING` |  |
| `id` | `STRING` |  |
| `label` | `INT` |  |
| `mbr_level_name` | `INT` |  |
| `avg_money` | `DOUBLE` |  |
| `avg_reduce_money` | `DOUBLE` |  |
| `reg_time` | `STRING` |  |
| `bill_count` | `STRING` |  |
| `account_money` | `DOUBLE` |  |
| `bill_count_3` | `STRING` |  |
| `account_money_3` | `DOUBLE` |  |
| `bill_cycle` | `STRING` |  |
| `dissipate_psd` | `DOUBLE` |  |
| `if_silent` | `INT` |  |
| `if_lower_price` | `INT` |  |
| `max_account_money` | `DOUBLE` |  |
| `account_money_psd` | `DOUBLE` |  |
| `dish_code` | `STRING` |  |
| `reduce_money` | `DOUBLE` |  |
| `average_reduce_money` | `DOUBLE` |  |
| `bill_pre_pro` | `DOUBLE` |  |
| `reduce_money_pro` | `DOUBLE` |  |
| `max_reduce_money` | `DOUBLE` |  |
| `coupons_count` | `BIGINT` |  |
| `hx_pro` | `DOUBLE` |  |
| `min_coupons` | `BIGINT` |  |
| `min_coupons_hx` | `BIGINT` |  |
| `min_coupons_hx_pro` | `DOUBLE` |  |
| `max_coupons` | `BIGINT` |  |
| `max_coupons_hx` | `BIGINT` |  |
| `max_coupons_hx_pro` | `DOUBLE` |  |
| `if_awaken` | `INT` |  |
| `reduce_money_book_pro` | `STRING` |  |
| `if_silent_1` | `INT` |  |
| `if_silent_2` | `INT` |  |
| `last_expense_time` | `DATETIME` |  |
| `last_m` | `INT` |  |
| `last_q` | `INT` |  |
| `last_dw` | `INT` |  |
| `last_wk` | `BIGINT` |  |
| `df_last_expense_time` | `INT` |  |
| `last_city` | `STRING` |  |
| `pro_id` | `STRING` |  |
| `most_fre_m` | `INT` |  |
| `m_ar_times` | `BIGINT` |  |
| `most_freq_q` | `INT` |  |
| `q_ar_times` | `BIGINT` |  |
| `most_freq_w` | `BIGINT` |  |
| `w_ar_times` | `BIGINT` |  |
| `avg_discount` | `DOUBLE` |  |
| `avg_person` | `DOUBLE` |  |
| `median_person` | `DOUBLE` |  |
| `min_account` | `DOUBLE` |  |
| `max_account` | `DOUBLE` |  |
| `median_account` | `DOUBLE` |  |
| `min_reduce` | `DOUBLE` |  |
| `max_reduce` | `DOUBLE` |  |
| `median_reduce` | `DOUBLE` |  |
| `avg_discount_2` | `DOUBLE` |  |
| `avg_per_discount_2` | `DOUBLE` |  |
| `avg_per_account_2` | `DOUBLE` |  |
| `usually_city` | `STRING` |  |
| `usually_city_times` | `INT` |  |
| `is_qw` | `INT` |  |
| `send_time_day` | `STRING` |  |
| `one_month_consume_times` | `BIGINT` |  |
| `one_month_avg_account` | `DOUBLE` |  |
| `one_m_avg_discount` | `DOUBLE` |  |
| `three_month_consume_times` | `BIGINT` |  |
| `three_month_avg_account` | `DOUBLE` |  |
| `three_m_avg_discount` | `DOUBLE` |  |
| `six_month_consume_times` | `BIGINT` |  |
| `six_month_avg_account` | `DOUBLE` |  |
| `six_m_avg_discount` | `DOUBLE` |  |
| `one_year_consume_times` | `BIGINT` |  |
| `one_year_avg_account` | `DOUBLE` |  |
| `one_year_avg_discount` | `DOUBLE` |  |
| `two_year_consume_times` | `BIGINT` |  |
| `two_y_avg_account` | `DOUBLE` |  |
| `two_y_avg_discount` | `DOUBLE` |  |
| `three_year_consume_times` | `BIGINT` |  |
| `three_year_avg_account` | `DOUBLE` |  |
| `three_year_avg_discount` | `DOUBLE` |  |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `type` | `STRING` |  |
