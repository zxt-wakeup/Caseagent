# argo_2.ads_argo_dish_profit_abcde_di

## 来源任务
- `knowledge/code/ads_acceptance_rate_warning_df.sql`
- `knowledge/code/ads_argo_dish_profit_abcde_di.sql`
- `knowledge/code/ads_forecast_dish_sale_monitor_df.sql`
- `knowledge/code/ads_gq_rate_monitor_df.sql`
- `knowledge/code/ads_material_configuration_monitor_df.sql`
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品Unicode |
| `dish_name` | `STRING` | 菜名 |
| `pay_money_30d` | `DOUBLE` | 菜品30天销量 |
| `total_pay_money` | `DOUBLE` | 门店30天销量营业额 |
| `cum_pay_money` | `DOUBLE` | 按照排名累计销量 |
| `cum_pct` | `DOUBLE` | 占比 |
| `abc_band` | `STRING` | ABC等级 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
