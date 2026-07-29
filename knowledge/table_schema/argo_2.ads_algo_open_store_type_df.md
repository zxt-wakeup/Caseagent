# argo_2.ads_algo_open_store_type_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` |  |
| `open_store_type` | `STRING` | 物料加入智能开货方式 |
| `days_since_inventory` | `STRING` | 最近盘点距开货日天数 |
| `days_since_opengoods` | `STRING` | 物料加入智能开货天数 |
| `recent_open_days` | `STRING` | 最近开货日距开货日天数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
