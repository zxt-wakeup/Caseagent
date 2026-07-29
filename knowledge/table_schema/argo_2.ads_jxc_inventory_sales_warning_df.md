# argo_2.ads_jxc_inventory_sales_warning_df

## 来源任务
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 开货日期 |
| `area` | `STRING` | 所属仓 |
| `parent_category_id` | `STRING` | 物料分类id |
| `parent_category_name` | `STRING` | 物料分类名称 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `forecast_qty` | `DOUBLE` | 昨日预测桌数 |
| `dr_real_qty` | `BIGINT` | 昨日实际桌数 |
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
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `if_consume` | `STRING` | 是否消耗品 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
