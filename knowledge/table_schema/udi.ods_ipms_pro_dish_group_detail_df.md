# udi.ods_ipms_pro_dish_group_detail_df

## 来源任务
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `company_id` | `STRING` |  |
| `group_relate_id` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `dish_relate_id` | `STRING` |  |
| `dish_standard_relate_id` | `STRING` |  |
| `standard_relate_id` | `STRING` |  |
| `relate_id` | `STRING` |  |
| `add_price` | `DECIMAL(20,8)` |  |
| `max_num` | `BIGINT` |  |
| `is_replace` | `STRING` |  |
| `sort_no` | `BIGINT` |  |
| `enable` | `STRING` |  |
| `disable_time` | `BIGINT` |  |
| `creator_id` | `STRING` |  |
| `create_time` | `BIGINT` |  |
| `modifier_id` | `STRING` |  |
| `modify_time` | `BIGINT` |  |
| `ts` | `BIGINT` |  |
| `dr` | `STRING` |  |
| `dish_id` | `STRING` |  |
| `precut_num` | `BIGINT` |  |
| `max_weight` | `STRING` | 最大限点重量 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
