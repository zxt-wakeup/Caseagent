<!-- generated-from-code-ddl -->
# `alg_prd.dwd_forecast_table_basedata_lgbm_di_test`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/孙文润_2022_11_29_11_08_25.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `city` | `STRING` | 城市编码 |
| `city_level` | `STRING` | 城市等级 |
| `province` | `STRING` | 省份编码 |
| `mj` | `STRING` | 是否美甲 |
| `type` | `STRING` | 菜品小类 |
| `wk` | `STRING` | 周几 |
| `adb_time` | `STRING` | 业务日期 |
| `weather_code` | `STRING` | 天气编码 |
| `air_temperature` | `STRING` | 温度 |
| `num_residence` | `STRING` | 住宅 |
| `num_school` | `STRING` | 学校 |
| `num_shopping` | `STRING` | 购物 |
| `num_catering` | `STRING` | 餐饮 |
| `num_sights` | `STRING` | 风景名胜 |
| `qty` | `STRING` | 销量 |
| `cycle_ratio` | `STRING` | 全城桌数同比* |
| `rise_ratio` | `STRING` | 全城门店上升比例* |
| `decline_ratio` | `STRING` | 全城门店下降比例* |
| `rise_offset` | `STRING` | 门店上升偏差 |
| `decline_offset` | `STRING` | 门店下降偏差 |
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
| `sum2` | `STRING` | 求和2* |
| `sum3` | `STRING` | 求和3 |
| `sum7` | `STRING` | 求和7 |
| `sum9` | `STRING` | 求和8,9* |
| `sum10` | `STRING` | 求和8,9,10 |
| `sum14` | `STRING` | 求和8-14 |
| `trend1` | `STRING` | lag1/lag8 |
| `trend2` | `STRING` | sum2/sum9* |
| `trend3` | `STRING` | sum3/sum10 |
| `trend7` | `STRING` | sum7/sum14 |
| `period` | `STRING` | lag7/sum7 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
