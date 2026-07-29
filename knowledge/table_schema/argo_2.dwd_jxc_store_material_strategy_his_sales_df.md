# argo_2.dwd_jxc_store_material_strategy_his_sales_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_jxc_store_material_yesterday_sales_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 父项类别 |
| `high_hist_sales` | `DOUBLE` | 最近一个非节假日高峰销量 |
| `low_hist_sales` | `STRING` | 最近一个非节假日低峰销量 |
| `max_sales` | `STRING` | MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量)<br> |
| `avg_hight_dailysales` | `DOUBLE` | 高峰均销量 |
| `avg_low_dailysales` | `DOUBLE` | 低峰均销量 |
| `order_date` | `STRING` | 订单日期 |
| `yesterday_sales` | `DOUBLE` | 昨日销量 |
| `strategy_his_sales` | `STRING` | 历史销量 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
