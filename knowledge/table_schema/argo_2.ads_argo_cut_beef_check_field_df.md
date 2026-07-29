# argo_2.ads_argo_cut_beef_check_field_df

## 来源任务
- `knowledge/code/ads_argo_cut_beef_check_field_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | POS门店ID |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `high_avg_order` | `DECIMAL(38,2)` | 高峰日均实际订货量 |
| `low_avg_order` | `DECIMAL(38,2)` | 低峰日均实际订货量 |
| `high_avg_sales` | `DECIMAL(38,2)` | 高峰日均实际销量 |
| `low_avg_sales` | `DECIMAL(38,2)` | 低峰日均实际销量 |
| `high_avg_dis_quantity` | `DECIMAL(38,2)` | 高峰日均促销数量 |
| `low_avg_dis_quantity` | `DECIMAL(38,2)` | 低峰日均促销数量 |
| `high_avg_dis_money` | `DECIMAL(38,2)` | 高峰日均动促优惠金额 |
| `low_avg_dis_money` | `DECIMAL(38,2)` | 低峰日均动促优惠金额 |
| `yesterday_order` | `DECIMAL(38,2)` | 昨日实际订货量 |
| `yesterday_sales` | `DECIMAL(38,2)` | 昨日实际销量 |
| `yesterday_dis_quantity` | `DECIMAL(38,2)` | 昨日动促数量 |
| `yesterday_real_table` | `DECIMAL(38,2)` | 昨日营业桌数 |
| `forecast_qty` | `DECIMAL(38,2)` | 明日预测桌数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
