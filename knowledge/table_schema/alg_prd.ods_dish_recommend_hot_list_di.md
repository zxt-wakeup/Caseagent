<!-- generated-from-code-ddl -->
# `alg_prd.ods_dish_recommend_hot_list_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/菜品推荐建表.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `list_code` | `STRING` | 榜单id |
| `list_name` | `STRING` | 榜单名称 |
| `foreign_name` | `STRING` | 对外名称 |
| `list_eff_start` | `STRING` | 榜单有效期开始时间 |
| `list_eff_end` | `STRING` | 榜单有效期结束时间 |
| `list_level` | `STRING` | 榜单级别* |
| `list_region` | `STRING` | 榜单地区* |
| `qty_choose` | `INT` | 菜品数量* |
| `qty_compute` | `STRING` | 销量计算周期* |
| `qty_up_time` | `STRING` | 销量更新周期 |
| `up_time` | `STRING` | 更新时间 |
| `rules_introduce` | `STRING` | 规则介绍 |
| `sales_show` | `STRING` | 销量展示 |
| `dish_type_parent_code` | `STRING` | 菜品分类* |
| `not_par_dish` | `STRING` | 不参与计算的菜品 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
