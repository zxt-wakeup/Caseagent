# argo_2.ads_forecast_data_fusion_std_fix_df

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料编码 |
| `fc_list` | `STRING` | 未来n天预测值 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
