# argo_2.ads_argo_position_gap_time_df

## 来源任务
- `knowledge/code/ads_argo_position_gap_time_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `data_type` | `STRING` | 日期类型 |
| `all_people_num` | `DOUBLE` | 门店总建议人数 |
| `priority` | `BIGINT` | 岗位优先级 |
| `position_code` | `STRING` | 岗位编码 |
| `position_name` | `STRING` | 岗位名称 |
| `position_people_num` | `DOUBLE` | 岗位建议人数 |
| `standard_shift_minutes` | `DECIMAL(38,18)` | 岗位班次标准时长（分钟） |
| `position_total_standard_minutes` | `DECIMAL(38,18)` | 岗位单日标准总工时（分钟）= 岗位建议人数 × 岗位班次标准时长 |
| `position_total_standard_seconds` | `DECIMAL(38,18)` | 岗位单日标准总工时（秒）= 岗位单日标准总工时（分钟）× 60 |
| `prepare_predict_seconds` | `DECIMAL(38,18)` | 单日原始备菜预测工时（秒） |
| `pass_dish_predict_seconds` | `DECIMAL(38,18)` | 单日原始上菜预测工时（秒），仅上菜窗口岗位有值 |
| `position_original_predict_seconds` | `DECIMAL(38,18)` | 岗位单日原始预测工时（秒），上菜窗口=备菜工时+上菜工时，其他岗位=备菜工时 |
| `position_original_gap_seconds` | `DECIMAL(38,18)` | 岗位单日原始预测缺口工时（秒）= 岗位单日标准总工时（秒）- 岗位单日原始预测工时（秒） |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
