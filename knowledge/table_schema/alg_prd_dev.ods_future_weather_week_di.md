<!-- generated-from-code-ddl -->
# `alg_prd_dev.ods_future_weather_week_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/天气特征表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店id |
| `areacode` | `STRING` | 城市编码 |
| `area` | `STRING` | 地区名称 |
| `daytime` | `STRING` | 预报时间 |
| `day_wind_direction` | `STRING` | 白天风向 |
| `day_wind_power` | `STRING` | 白天风力 |
| `day_weather_code` | `STRING` | 白天天气编码 |
| `day_weather` | `STRING` | 白天天气 |
| `day_air_temperature` | `STRING` | 白天气温 |
| `night_wind_direction` | `STRING` | 晚上风向 |
| `night_wind_power` | `STRING` | 晚上风力 |
| `night_weather_code` | `STRING` | 晚上天气编码 |
| `night_weather` | `STRING` | 晚上天气 |
| `night_air_temperature` | `STRING` | 晚上气温 |
| `etl_time` | `STRING` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
