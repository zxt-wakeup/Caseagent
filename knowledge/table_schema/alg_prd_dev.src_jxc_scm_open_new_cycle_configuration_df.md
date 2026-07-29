<!-- generated-from-code-ddl -->
# `alg_prd_dev.src_jxc_scm_open_new_cycle_configuration_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/0808开货频率逻辑更新.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_id` | `STRING` | 自建一级分类id |
| `parent_category_name` | `STRING` | 自建一级分类名称 |
| `config_type` | `BIGINT` | 0:门店-物料； 1:门店； 2:门店-分类 |
| `cycle_type` | `STRING` | 周期类型（开货频率） 日:day 周:week 月:month |
| `time_interval` | `BIGINT` | 间隔 |
| `cycle` | `STRING` | 周期 （周一、周三等或者1日、3日等） |
| `no_open_date_type` | `BIGINT` | 不开货日期类型 1：重复日期 2：固定日期 |
| `no_open_date` | `STRING` | 不开货日期 （重复日期或者固定时间段） |
| `open_goods_status` | `BIGINT` | 门店是否可开货,1:可开货，0:不可开货 |
| `dr` | `STRING` | 删除标识  N:正常  Y:删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 更新人 |
| `create_time` | `DATETIME` | 创建时间 |
| `modify_time` | `DATETIME` | 更新时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
