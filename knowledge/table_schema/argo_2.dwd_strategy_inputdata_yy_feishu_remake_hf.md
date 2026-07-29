# argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf

## 来源任务
- `knowledge/code/ads_algo_strategy_final_date_df.sql`
- `knowledge/code/dwd_strategy_inputdata_merge_hf.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_feishu_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `order_date` | `STRING` | 订货日期 |
| `order_freq` | `STRING` | 开货频率 |
| `material_name` | `STRING` | 物料名称 |
| `category_name` | `STRING` | 类别名称 |
| `supplier` | `STRING` | 供应商 |
| `cutoff_flag` | `INT` | 早截单标志 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
