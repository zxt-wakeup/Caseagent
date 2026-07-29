# alg_prd.ads_scm_order_freq_conf_df

## 来源任务
- `knowledge/code/de_feishu_push_check_data_hf.py`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` |  |
| `pos_store_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料编码 |
| `order_date_source` | `STRING` | 开货日期来源 1：门店，2：运营-门店，3：运营-分类，4：运营-物料 |
| `order_date` | `STRING` | 门店物料开货日期 |
| `etl_time` | `STRING` | 数据时间 |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
