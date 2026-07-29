# cmdm.dim_date_ya

## 来源任务
- `knowledge/code/dwd_algo_material_order_num_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`
- `knowledge/code/dwd_dish_level_ABC_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `date_key` | `STRING` | 日历日期 |
| `date_time` | `DATETIME` | 日历时间戳 |
| `calendar_year` | `INT` | 日历年 |
| `is_first_half_year` | `INT` | 是否上半年 |
| `half_year_name` | `STRING` | 上半年或下半年 |
| `is_leap_year` | `INT` | 是否闰年 |
| `quarter_of_year` | `INT` | 季度 |
| `quarter_name` | `STRING` | 季度名称 |
| `month_of_year` | `INT` | 月份 |
| `month_of_year_name` | `STRING` | 月份名称 |
| `week_of_year` | `INT` | 一年第几周 |
| `day_of_week` | `INT` | 一周第几天 |
| `day_of_week_name` | `STRING` | 星期几 |
| `day_of_month` | `INT` | 一个月第几天 |
| `day_of_year` | `INT` | 一年第几天 |
| `is_last_day_of_month` | `INT` | 是否一个月最后一天 |
| `is_weekend` | `INT` | 是否周末日 |
| `is_holiday` | `INT` | 是否节假日 |
| `lunar_date` | `STRING` | 农历日期 |
| `is_solar_term` | `INT` | 是否节气日 |
| `solar_term_name` | `STRING` | 节气日或非节气日 |
| `is_working_day` | `INT` | 是否工作日 |
| `holiday_type` | `INT` | 日历天类型:1：工作日；2：周末（和假期连着按假期，因节假日调休上班按工作日算; ：清明；4：五一；5：端午；6：中秋（如果和国庆连着按国庆）7：国庆；8：春节；9：春节和国庆前后两日;10:元旦 |
| `other_holiday_type` | `INT` | 日历天类型:1：平时 2：元宵节 3:情人节 4：母亲节 5：儿童节 6：父亲节 7：七夕；8：重阳；9：万圣节 10:圣诞 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| 无 |  |  |
