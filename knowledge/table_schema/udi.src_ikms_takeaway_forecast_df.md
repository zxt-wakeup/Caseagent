# udi.src_ikms_takeaway_forecast_df

## 来源任务
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `standard_code` | `STRING` | 菜品编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `rain_1_4` | `BIGINT` | 周内，下雨 |
| `rain_5_7` | `BIGINT` | 周六日，下雨 |
| `n_rain_1_4` | `BIGINT` | 周内，不下雨 |
| `n_rain_5_7` | `BIGINT` | 周六日，不下雨 |
| `standard_name` | `STRING` | 菜品名称 |
| `remark` | `STRING` | 备注 |
| `moq` | `INT` | 开货规格 |
| `week1_4_ratio` | `DOUBLE` | 工作日上浮比例 |
| `week_5_ratio` | `DOUBLE` | 周五上浮比例 |
| `week_6_ratio` | `DOUBLE` | 周六上浮比例 |
| `week_7_ratio` | `DOUBLE` | 周日上浮比例 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
