# argo_2.src_ieos_marketing_calendar_df

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/src_ieos_marketing_calendar_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `use_date` | `DATE` | 使用日期 |
| `week_day` | `STRING` | 星期 |
| `festival_holiday` | `STRING` | 节假日 |
| `date_attribute` | `INT` | 日期属性,1:高峰,2:低峰 |
| `rest_day_status` | `INT` | 休息日,1:上班日,2:调休日 |
| `sales_blacklist` | `INT` | 销售黑名单1:是,0:否 |
| `festival_holiday_num` | `DOUBLE` | 节假日系数(算法推送) |
| `create_name` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_name` | `STRING` | 更新人 |
| `update_time` | `DATETIME` | 更新时间 |
| `push_status` | `INT` | 推送状态 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
