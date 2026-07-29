<!-- generated-from-code-ddl -->
# `argo_2_dev.dws_dish_seq2seq_train_sample_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/样本表建表.sql`、`knowledge/code/王晓阳_2026_06_16_20_18_53.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | POS门店ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `biz_date` | `STRING` | 业务日yyyymmdd |
| `cutoff_hour` | `BIGINT` | 截断自然小时(9~23) |
| `cutoff_hour_seq` | `BIGINT` | 截断业务序( cutoff_hour-8 ) |
| `input_len` | `BIGINT` | 输入序列长度 |
| `output_len` | `BIGINT` | 输出序列长度 |
| `input_hours` | `STRING` | 输入窗口自然小时,逗号分隔,按biz_hour_seq排序 |
| `input_sale_qty` | `STRING` | 输入窗口小时销量,逗号分隔 |
| `output_hours` | `STRING` | 输出窗口自然小时,逗号分隔 |
| `output_sale_qty` | `STRING` | 输出窗口小时销量(label),逗号分隔 |
| `input_sale_qty_sum` | `DOUBLE` | 输入窗口销量合计 |
| `output_sale_qty_sum` | `DOUBLE` | 输出窗口销量合计(label合计) |
| `future_weather_code` | `STRING` | 输出窗口逐小时天气编码,逗号分隔 |
| `future_air_temperature` | `STRING` | 输出窗口逐小时气温,逗号分隔 |
| `future_hour_sin` | `STRING` | 输出窗口逐小时sin编码,逗号分隔 |
| `future_hour_cos` | `STRING` | 输出窗口逐小时cos编码,逗号分隔 |
| `future_is_lunch_peak` | `STRING` | 输出窗口午高峰标志,逗号分隔 |
| `future_is_dinner_peak` | `STRING` | 输出窗口晚高峰标志,逗号分隔 |
| `date_attribute` | `STRING` | 业务日高低峰属性 |
| `is_holiday` | `BIGINT` | 是否节假日 |
| `is_weekend` | `BIGINT` | 是否周末 |
| `etl_time` | `DATETIME` | 写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区=业务日biz_date |
