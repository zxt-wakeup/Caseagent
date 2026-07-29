# argo_2.dwd_jxc_dish_on_df

## 来源任务
- `knowledge/code/dwd_jxc_dish_on_df.sql`
- `knowledge/code/dws_stagint_jxc_dish_on_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `process_status_name` | `STRING` | 流程状态 |
| `pos_store_id` | `STRING` | 门店pos id |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `off_shelf_time` | `STRING` | 生效时间 |
| `off_shelf_date` | `STRING` | 生效时间 |
| `submit_time` | `STRING` | 提交时间 |
| `submit_date` | `STRING` | 提交时间 |
| `brand_name` | `STRING` | 品牌名称 |
| `dish_on_type` | `STRING` | 上架类型 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
