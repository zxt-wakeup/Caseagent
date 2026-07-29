<!-- generated-from-code-ddl -->
# `alg_prd.dim_date_ya_new`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/节假日优化预测0409.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `date_key` | `STRING` | 日历日期 |
| `date_time` | `STRING` | 日历时间戳 |
| `calendar_year` | `STRING` | 日历年 |
| `is_first_half_year` | `STRING` | 是否上半年 |
| `half_year_name` | `STRING` | 上半年或下半年 |
| `is_leap_year` | `STRING` | 是否闰年 |
| `quarter_of_year` | `STRING` | 季度 |
| `quarter_name` | `STRING` | 季度名称 |
| `month_of_year` | `STRING` | 月份 |
| `month_of_year_name` | `STRING` | 月份名称 |
| `week_of_year` | `STRING` | 一年第几周 |
| `day_of_week` | `STRING` | 一周第几天 |
| `day_of_week_name` | `STRING` | 星期几 |
| `day_of_month` | `STRING` | 一个月第几天 |
| `day_of_year` | `STRING` | 一年第几天 |
| `is_last_day_of_month` | `STRING` | 是否一个月最后一天 |
| `is_weekend` | `STRING` | 是否周末日 |
| `is_holiday` | `STRING` | 是否节假日 |
| `lunar_date` | `STRING` | 农历日期 |
| `is_solar_term` | `STRING` | 是否节气日 |
| `solar_term_name` | `STRING` | 节气日或非节气日 |
| `is_working_day` | `STRING` | 是否工作日 |
| `holiday_type` | `STRING` | 日历天类型:1：工作日；2：周末（和假期连着按假期，因节假日调休上班按工作日算; ：清明；4：五一；5：端午；6：中秋（如果和国庆连着按国庆）7：国庆；8：春节；9：春节和国庆前后两日;10:元旦 |
| `other_holiday_type` | `STRING` | 日历天类型:1：平时 2：元宵节 3:情人节 4：母亲节 5：儿童节 6：父亲节 7：七夕；8：重阳；9：万圣节 10:圣诞 |
| `is_holiday_all` | `STRING` | 是否节假日预测 |
| `is_calendar_type` | `STRING` | 节假日类型 |
| `is_calendar_type_name` | `STRING` | 节假日类型名称 |
| `is_calendar_day` | `STRING` | 节假日第几天 |
| `is_calendar_period` | `STRING` | 节假日区间 |
| `calendar_peak` | `STRING` | 节前高低峰参考日(1为高峰2为低峰) |
| `if_x_num` | `STRING` | 节假日距前后休息日天数 |

## 分区

DDL 中未声明分区字段。
