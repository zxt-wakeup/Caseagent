<!-- generated-from-code-ddl -->
# `alg_prd.dwd_forecast_material_classify_features_di_v1`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/特征构建建表语句.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `daytime` | `STRING` | 预报时间 |
| `day_weather` | `STRING` | 白天天气情况 |
| `day_weather_code` | `STRING` | 白天天气编码 |
| `night_weather` | `STRING` | 晚上天气情况 |
| `night_weather_code` | `STRING` | 晚上天气编码 |
| `day_air_temperature` | `STRING` | 白天天气气温 |
| `night_air_temperature` | `STRING` | 晚上天气气温 |
| `area_city_id` | `STRING` | 城市 |
| `area_level` | `STRING` | 城市等级 |
| `format_open_date` | `STRING` | 开业日期 |
| `city_name` | `STRING` | 城市名 |
| `province_name` | `STRING` | 省 |
| `is_last_day_of_month` | `STRING` | 是否月末 |
| `is_weekend` | `STRING` | 是否周末 |
| `is_holiday` | `STRING` | 是否节假日 |
| `is_solar_term` | `STRING` | 是否节气 |
| `is_working_day` | `STRING` | 是否工作日 |
| `holiday_type` | `STRING` | 节假日类型 |
| `other_holiday_type` | `STRING` | 其他节假日类型 |
| `shop_id` | `STRING` | 门店id |
| `material_code` | `STRING` | 原料code |
| `material_name` | `STRING` | 原料名 |
| `parent_category_name` | `STRING` | 父类名 |
| `parent_category_id` | `STRING` | 父类id |
| `category_name` | `STRING` | 类名 |
| `busi_date` | `STRING` | 计算日 |
| `qty` | `STRING` | 销量 |
| `material_base_unit_name` | `STRING` | 基本单位名 |
| `material_base_unit_code` | `STRING` | 基本单位code |
| `day_type` | `STRING` | 日期类型 |
| `lag1` | `STRING` | 延1 |
| `lag2` | `STRING` | 延2 |
| `lag3` | `STRING` | 延3 |
| `lag4` | `STRING` | 延4 |
| `lag5` | `STRING` | 延5 |
| `lag6` | `STRING` | 延6 |
| `lag7` | `STRING` | 延7 |
| `lag8` | `STRING` | 延8 |
| `lag9` | `STRING` | 延9 |
| `lag10` | `STRING` | 延10 |
| `lag11` | `STRING` | 延11 |
| `lag12` | `STRING` | 延12 |
| `lag13` | `STRING` | 延13 |
| `lag14` | `STRING` | 延14 |
| `sum2` | `STRING` | 求和2 |
| `sum3` | `STRING` | 求和3 |
| `sum7` | `STRING` | 求和7 |
| `sum9` | `STRING` | 求和8,9 |
| `sum10` | `STRING` | 求和8,9,10 |
| `sum14` | `STRING` | 求和8-14 |
| `trend1` | `STRING` | lag1/lag8 |
| `trend2` | `STRING` | lag2/lag8 |
| `trend3` | `STRING` | sum3/sum10 |
| `trend7` | `STRING` | sum7/sum14 |
| `period` | `STRING` | lag7/sum7 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
