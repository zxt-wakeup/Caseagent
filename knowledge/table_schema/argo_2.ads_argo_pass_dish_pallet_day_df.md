# argo_2.ads_argo_pass_dish_pallet_day_df

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_position_gap_time_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | POS系统门店ID，门店唯一标识 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_date` | `STRING` | 预测日期 |
| `group_role_code` | `STRING` | 岗位编码 |
| `group_role_name` | `STRING` | 岗位名称 |
| `day_sales` | `DOUBLE` | 菜品全天预测销量 |
| `day_trans` | `DOUBLE` | 单日原始上菜预测托盘量（∑单日各个小时原始上菜预测托盘量) |
| `serving_standard_seconds` | `DECIMAL(38,18)` | 上菜标准工时（秒） |
| `pass_dish_time_day` | `DECIMAL(38,18)` | 单日原始上菜预测工时（秒）单日原始上菜预测托盘量×上菜标准工时（秒） |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
