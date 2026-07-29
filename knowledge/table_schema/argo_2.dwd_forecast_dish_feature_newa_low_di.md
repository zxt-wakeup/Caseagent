# argo_2.dwd_forecast_dish_feature_newa_low_di

## 来源任务
- `knowledge/code/dwd_forecast_dish_feature_newa_low_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `area_city_id` | `STRING` | 城市区域ID |
| `area_level` | `STRING` | 区域等级 |
| `pro_id` | `STRING` | 省份/区域ID |
| `mj` | `STRING` | 门店面积/门店属性 |
| `dish_type_children_code` | `STRING` | 菜品子类编码 |
| `day_of_week` | `STRING` | 星期 |
| `bizdate` | `STRING` | 业务日期 |
| `day_weather_code` | `STRING` | 白天天气编码 |
| `day_air_temperature` | `STRING` | 白天气温 |
| `night_weather_code` | `STRING` | 夜间天气编码 |
| `night_air_temperature` | `STRING` | 夜间气温 |
| `num_residence` | `STRING` | 住宅数量 |
| `num_school` | `INT` | 学校数量 |
| `num_shopping` | `INT` | 商圈/购物场所数量 |
| `num_catering` | `INT` | 餐饮场所数量 |
| `num_sights` | `INT` | 景点数量 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `sale_quantity` | `BIGINT` | 销售数量 |
| `revise_quantity` | `STRING` | 修正销量/模型预测目标 |
| `baseline_forecast_qty` | `STRING` | 基线预测销量 |
| `dish_type_parent_code` | `STRING` | 菜品父类编码 |
| `dish_price` | `DECIMAL(38,18)` | 菜品价格 |
| `dish_type` | `STRING` | 菜品类型 |
| `dish_code` | `STRING` | 菜品编码 |
| `ds` | `STRING` | 业务日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期 |
