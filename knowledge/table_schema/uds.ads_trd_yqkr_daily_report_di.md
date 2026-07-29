# uds.ads_trd_yqkr_daily_report_di

## 来源任务
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`
- `knowledge/code/dwd_small_test_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `adb_time` | `STRING` | 业务日期 |
| `data_time` | `DATETIME` | 数据时间 |
| `brand_name` | `STRING` | 品牌名称 |
| `shop_id` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_table_num` | `BIGINT` | 门店餐位数 |
| `people_qty` | `DOUBLE` | 就餐人数 |
| `orig_total` | `DOUBLE` | 营业金额 |
| `income_total` | `DOUBLE` | 纯收金额 |
| `disc_total` | `DOUBLE` | 优惠金额 |
| `table_num` | `DOUBLE` | 营业桌数 |
| `table_num_morning` | `DOUBLE` | 早市营业桌数（8:00-13:59） |
| `table_num_afternoon` | `DOUBLE` | 午市营业桌数（14:00-16:59） |
| `table_num_night` | `DOUBLE` | 晚市营业桌数（17:00-21:59） |
| `table_num_evening` | `DOUBLE` | 夜市营业桌数（22:00-23:59 0:00-7:59） |
| `holiday_note` | `STRING` | 节假日说明 |
| `week_china` | `STRING` | 中文星期几 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `emp_discount_50_table_num` | `DOUBLE` | 员工餐5折营业桌数 |
| `table_num_v1` | `DOUBLE` | 营业桌数_v1 |
| `table_num_morning_v1` | `DOUBLE` | 早市营业桌数_v1 8:00-13:59 |
| `table_num_afternoon_v1` | `DOUBLE` | 午市营业桌数_v1 14:00-16:59 |
| `table_num_night_v1` | `DOUBLE` | 晚市营业桌数_v1 17:00-21:59 |
| `table_num_evening_v1` | `DOUBLE` | 夜市营业桌数_v1 22:00-23:59 0:00-7:59 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
