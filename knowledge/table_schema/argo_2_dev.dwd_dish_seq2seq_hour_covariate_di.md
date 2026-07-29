<!-- generated-from-code-ddl -->
# `argo_2_dev.dwd_dish_seq2seq_hour_covariate_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/小时协变量.sql`、`knowledge/code/小时协变量副本.sql`、`knowledge/code/王晓阳_2026_06_16_10_38_09.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `biz_date` | `STRING` | 业务日yyyymmdd |
| `biz_hour` | `BIGINT` | 自然小时0~23 |
| `biz_hour_seq` | `BIGINT` | 业务日内小时序号:8->0,...,7->23 |
| `order_ds` | `STRING` | 该小时所属自然日yyyymmdd |
| `day_of_week` | `BIGINT` | 星期(1~7) |
| `is_solar_term` | `BIGINT` | 是否节气 |
| `is_working_day` | `BIGINT` | 是否工作日 |
| `holiday_type` | `BIGINT` | 节假日类型 |
| `other_holiday_type` | `BIGINT` | 其他节假日类型 |
| `is_holiday` | `BIGINT` | 是否节假日 |
| `is_weekend` | `BIGINT` | 是否周末 |
| `is_makeup_workday` | `BIGINT` | 是否调休上班 |
| `days_to_holiday` | `BIGINT` | 距下个节假日天数 |
| `days_after_holiday` | `BIGINT` | 距上个节假日天数 |
| `is_holiday_lead_1` | `BIGINT` | 是否节前1天 |
| `is_holiday_lead_3` | `BIGINT` | 是否节前3天内 |
| `is_holiday_lead_7` | `BIGINT` | 是否节前7天内 |
| `is_holiday_lag_1` | `BIGINT` | 是否节后1天 |
| `is_holiday_lag_3` | `BIGINT` | 是否节后3天内 |
| `is_holiday_lag_7` | `BIGINT` | 是否节后7天内 |
| `holiday_span_day_idx` | `BIGINT` | 连休第几天 |
| `holiday_span_days` | `BIGINT` | 连休总天数 |
| `date_attribute` | `STRING` | 日期属性:1高峰2低峰 |
| `festival_holiday` | `STRING` | 节日名称 |
| `festival_holiday_num` | `BIGINT` | 节日序号 |
| `rest_day_status` | `BIGINT` | 休息日状态 |
| `sales_blacklist` | `BIGINT` | 销售黑名单标记 |
| `areacode` | `STRING` | 区域编码 |
| `weather_code` | `STRING` | 按小时选取的天气编码 |
| `air_temperature` | `STRING` | 按小时选取的气温 |
| `day_weather_code` | `STRING` | 白天天气编码 |
| `day_air_temperature` | `STRING` | 白天气温 |
| `night_weather_code` | `STRING` | 夜间天气编码 |
| `night_air_temperature` | `STRING` | 夜间气温 |
| `hour_sin` | `DOUBLE` | 小时正弦编码 |
| `hour_cos` | `DOUBLE` | 小时余弦编码 |
| `is_lunch_peak` | `BIGINT` | 是否午高峰(11~13) |
| `is_dinner_peak` | `BIGINT` | 是否晚高峰(17~20) |
| `is_after_midnight` | `BIGINT` | 是否跨日清晨段(0~7) |
| `etl_time` | `DATETIME` | 写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区=业务日biz_date |
