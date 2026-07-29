# alg_prd.ads_open_material_off_di

## 来源任务
- `knowledge/code/ads_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `material_updown_type` | `STRING` | 物料上下架类型 |
| `last_modify_time` | `STRING` | 下架时间 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_list` | `STRING` | 菜品信息 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `if_open` | `STRING` | 是否智能开货物料 |
| `if_replace_open` | `STRING` | 是否配置替换物料集 |
| `is_open_material` | `STRING` | 蜀海是否可开货 |
| `task_config_status` | `STRING` | 是否可加入智能物料 |
| `bom_name` | `STRING` | 物料集名称 |
| `re_material_code` | `STRING` | 替换物料编码 |
| `re_material_name` | `STRING` | 替换物料名称 |
| `parent_category_name` | `STRING` | 一级物料分类 |
| `category_name` | `STRING` | 二级物料分类 |
| `direct_delivery_open_status` | `STRING` | 直送是否可开货 |
| `area` | `STRING` | 大仓 |
| `bp_if_open` | `STRING` | 是否可智能开货物料(非替换物料) |
| `dish_if_sale` | `STRING` | 菜品是否在售 |
| `mat_status` | `STRING` | 店物料处理状态 |
| `is_blacklist` | `STRING` | 黑名单物料 |
| `is_clutter` | `STRING` | 小料台物料 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
