# argo_2.dws_chain_algo_next_frequency_forecast_df

## 来源任务
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`
- `knowledge/code/dws_algo_day_diff_df.sql`
- `knowledge/code/dws_chain_algo_next_frequency_forecast_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID |
| `store_code` | `STRING` | 门店code |
| `material_code` | `STRING` | 物料编码 |
| `start_date` | `STRING` | 开货日期 |
| `end_start` | `STRING` | 截止日期 |
| `day_diff` | `STRING` | 备货天数 |
| `onthewaynum` | `STRING` | 备货数量(基本单位) |
| `parent_category_id` | `STRING` | 物料类别编码 |
| `parent_category_name` | `STRING` | 物料类别名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
