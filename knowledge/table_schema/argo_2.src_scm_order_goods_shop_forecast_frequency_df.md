# argo_2.src_scm_order_goods_shop_forecast_frequency_df

## 来源任务
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/src_scm_order_goods_shop_forecast_frequency_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `rule_type` | `STRING` | 规则类型 |
| `rule_name` | `STRING` | 规则名称 |
| `config_date` | `DATETIME` | 开货日期 |
| `create_time` | `DATETIME` | 创建时间 |
| `creator` | `STRING` | 创建人 |
| `creator_code` | `STRING` | 创建人Code |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
