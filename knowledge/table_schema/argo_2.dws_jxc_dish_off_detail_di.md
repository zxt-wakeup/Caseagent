# argo_2.dws_jxc_dish_off_detail_di

## 来源任务
- `knowledge/code/ads_jxc_dish_on_off_alarm.py`
- `knowledge/code/dish_on.sql`
- `knowledge/code/dws_jxc_dish_off_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `proces_type` | `STRING` | 处理类型 |
| `off_shelf_date` | `STRING` | 生效时间 |
| `process_status_name` | `STRING` | 处理状态名称 |
| `pos_store_id` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `area` | `STRING` | 大区 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_category` | `STRING` | 菜品分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 一级物料分类 |
| `category_name` | `STRING` | 二级物料分类 |
| `if_open` | `STRING` | 是否智能开货物料 |
| `if_replace_open` | `STRING` | 是否配置替换物料集 |
| `bom_list` | `STRING` | 替换物料集信息 |
| `is_open_material` | `STRING` | 蜀海是否可开货 |
| `direct_delivery_open_status` | `STRING` | 直送是否可开货 |
| `task_config_status` | `STRING` | 是否可加入智能物料 |
| `dish_list` | `STRING` | 物料对应其他菜品 |
| `recent_open_day` | `STRING` | 最近开货日 |
| `re_name` | `STRING` | 物料集信息 |
| `is_blacklist` | `STRING` | 是否黑名单物料 |
| `is_clutter` | `STRING` | 小料台物料 |
| `mat_status` | `STRING` | 店物料处理状态 |
| `dish_list_u` | `STRING` | 替换菜品 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
