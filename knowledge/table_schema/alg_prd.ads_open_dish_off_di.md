# alg_prd.ads_open_dish_off_di

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dish_off.sql`
- `knowledge/code/dish_on.sql`
- `knowledge/code/dwd_algo_dish_new_days_type_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dish_updown_type` | `STRING` | 菜品上下架类型 |
| `updown_time` | `STRING` | 上下架时间 |
| `process_type` | `STRING` | 流程状态 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_type` | `STRING` | 分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `if_open` | `STRING` | 是否智能开货物料 |
| `if_replace_open` | `STRING` | 是否配置替换物料集 |
| `is_open_material` | `STRING` | 蜀海是否可开货 |
| `task_config_status` | `STRING` | 是否可加入智能物料 |
| `parent_category_name` | `STRING` | 一级物料分类 |
| `category_name` | `STRING` | 二级物料分类 |
| `direct_delivery_open_status` | `STRING` | 直送是否可开货 |
| `bom_list` | `STRING` | 物料集信息 |
| `dish_list` | `STRING` | 物料关联菜品列表 |
| `recent_open_day` | `STRING` | 最近开货日 |
| `area` | `STRING` | 大仓 |
| `re_name` | `STRING` | 物料集名称 |
| `mat_status` | `STRING` | 店物料处理状态 |
| `dish_list_u` | `STRING` | 替换菜品（新增字段） |
| `is_blacklist` | `STRING` | 黑名单物料 |
| `is_clutter` | `STRING` | 小料台物料 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
