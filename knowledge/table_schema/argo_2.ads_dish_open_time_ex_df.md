# argo_2.ads_dish_open_time_ex_df

## 来源任务
- `knowledge/code/ads_dish_open_time_ex_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 点菜下单id |
| `dish_code` | `STRING` | 账单编号 |
| `dish_unicode` | `STRING` | 菜品短编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `busi_date` | `STRING` | 业务日期 |
| `work_shift` | `STRING` | 白班夜班 |
| `dish_sales` | `STRING` | 菜品销量 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
