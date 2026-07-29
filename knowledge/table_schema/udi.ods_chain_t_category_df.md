# udi.ods_chain_t_category_df

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/ads_scm_customer_product_abnormal_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_consumables_rel_df.sql`
- `knowledge/code/ads_scm_customer_product_shelflife_rel_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键id |
| `category_id` | `STRING` | 类目id |
| `category_name` | `STRING` | 类目名称 |
| `parent_category_id` | `STRING` | 父类目id |
| `category_group_id` | `STRING` | 类目id组 |
| `level` | `BIGINT` | 层级 |
| `sort` | `BIGINT` | 排序 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `DATETIME` | 最后修改时间 |
| `dr` | `STRING` |  |
| `lastest_update_time` | `DATETIME` |  |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `DATETIME` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
