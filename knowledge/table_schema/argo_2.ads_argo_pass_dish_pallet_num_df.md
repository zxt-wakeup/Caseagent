# argo_2.ads_argo_pass_dish_pallet_num_df

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_num_df.sql`
- `knowledge/code/ads_argo_tran_dish_suggest_df.sql`
- `knowledge/code/de_feishu_dish_pallent_num_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | POS系统门店ID，门店唯一标识 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `hh` | `INT` | 小时，取值范围通常为0-23 |
| `sum_dish_sales_hh` | `DOUBLE` | 菜品小时预测销量 |
| `avg_dish_tran` | `DOUBLE` | 单托上菜份数 |
| `tran_num` | `DOUBLE` | 小时上菜托盘数 |
| `yesterday_tran` | `DOUBLE` | 昨日门店总上菜托盘数 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
