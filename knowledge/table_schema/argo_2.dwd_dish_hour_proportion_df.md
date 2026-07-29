# argo_2.dwd_dish_hour_proportion_df

## 来源任务
- `knowledge/code/dwd_dish_hour_forecast_df.sql`
- `knowledge/code/dwd_dish_hour_proportion_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | POS系统门店ID，门店唯一标识 |
| `store_code` | `STRING` | 门店编码 |
| `date_type` | `INT` | 日期类型，如工作日、周末、节假日 |
| `dish_unicode` | `STRING` | 菜品唯一编码 |
| `hh` | `INT` | 小时，取值范围通常为0-23 |
| `hour_sale_cnt` | `BIGINT` | 历史小时销 |
| `day_sale_cnt` | `BIGINT` | 历史全天销量 |
| `hour_sale_ratio` | `DOUBLE` | 小时销量占全天销量比例 |
| `dish_type_parent_code` | `STRING` | 菜品一级分类编码 |
| `dish_type_parent_name` | `STRING` | 菜品一级分类名称 |
| `dish_type_children_code` | `STRING` | 菜品二级分类编码 |
| `dish_type_children_name` | `STRING` | 菜品二级分类名称 |
| `ds` | `STRING` | 分区日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期 |
