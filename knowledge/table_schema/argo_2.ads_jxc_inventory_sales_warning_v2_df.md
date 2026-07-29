<!-- generated-from-code-ddl -->
# `argo_2.ads_jxc_inventory_sales_warning_v2_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `adb_time` | `STRING` | 开货日期 |
| `area` | `STRING` | 所属仓 |
| `parent_category_id` | `STRING` | 物料分类id |
| `parent_category_name` | `STRING` | 物料分类名称 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_qty` | `DOUBLE` | 物料推荐量 |
| `mat_qty` | `DOUBLE` | 物料销售量 |
| `dish_for_qty` | `DOUBLE` | 菜品预测量 |
| `dish_real_qty` | `DOUBLE` | 菜品销售量 |
| `ql_qty` | `DOUBLE` | 销售物料 |
| `gq_qty` | `DOUBLE` | 沽清物料 |
| `top2` | `BIGINT` | 连续2天高估店品 |
| `low2` | `BIGINT` | 连续2天低估店品 |
| `algo_yy` | `DOUBLE` | 运营采纳量 |
| `algo_st` | `DOUBLE` | 门店采纳量 |
| `yy_st` | `DOUBLE` | 门店修改量 |
| `zs` | `DOUBLE` | 推荐条数 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
