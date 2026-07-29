# argo_2.dim_jxc_store_material_base_df

## 来源任务
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_negative_inventory_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_on_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店POS ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 一级类目名称 |
| `category_name` | `STRING` | 二级类目名称 |
| `if_open` | `STRING` | 是否智能开货物料 |
| `if_replace_open` | `STRING` | 是否配置替换物料集 |
| `bom_list` | `STRING` | 替换物料集信息 |
| `is_open_material` | `STRING` | 蜀海是否可开货 |
| `direct_delivery_open_status` | `STRING` | 直送是否可开货 |
| `task_config_status` | `STRING` | 是否可加入智能物料 |
| `recent_open_day` | `STRING` | 最近开货日 |
| `is_blacklist` | `STRING` | 是否黑名单物料 |
| `is_clutter` | `STRING` | 小料台物料 |
| `available_stock` | `STRING` |  |
| `recent_ship_num` | `STRING` | 最近一次开货的交货日期对应的订单数量 |
| `recent_delivery_date` | `STRING` | 最近一次开货的交货日期 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
