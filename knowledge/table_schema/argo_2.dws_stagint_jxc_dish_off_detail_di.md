# argo_2.dws_stagint_jxc_dish_off_detail_di

## 来源任务
- `knowledge/code/dws_jxc_dish_off_detail_di.sql`
- `knowledge/code/dws_jxc_dish_on_detail_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `proces_type` | `STRING` |  |
| `off_shelf_date` | `DATETIME` |  |
| `process_status_name` | `STRING` |  |
| `pos_store_id` | `STRING` |  |
| `store_name` | `STRING` |  |
| `area` | `STRING` |  |
| `dish_code` | `STRING` |  |
| `dish_name` | `STRING` |  |
| `dish_category` | `STRING` |  |
| `material_code` | `STRING` |  |
| `material_name` | `STRING` |  |
| `parent_category_name` | `STRING` |  |
| `category_name` | `STRING` |  |
| `if_open` | `STRING` |  |
| `if_replace_open` | `STRING` |  |
| `bom_list` | `STRING` |  |
| `is_open_material` | `STRING` |  |
| `direct_delivery_open_status` | `STRING` |  |
| `task_config_status` | `STRING` |  |
| `dish_list` | `STRING` |  |
| `recent_open_day` | `STRING` |  |
| `re_name` | `STRING` |  |
| `is_blacklist` | `STRING` |  |
| `is_clutter` | `STRING` |  |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
