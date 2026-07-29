# alg_prd.ods_future_weather_info_di

## 来源任务
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `areacode` | `STRING` | 地区code |
| `areaid` | `STRING` | 地区id |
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
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
