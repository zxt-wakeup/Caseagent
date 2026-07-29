# udi.ods_ipms_pro_dish_group_df

## 来源任务
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `company_id` | `STRING` |  |
| `dish_relate_id` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `relate_id` | `STRING` |  |
| `name` | `STRING` |  |
| `allow_dish_num` | `BIGINT` |  |
| `sort_no` | `BIGINT` |  |
| `group_type` | `BIGINT` |  |
| `model_type` | `BIGINT` |  |
| `pot_type_id` | `STRING` |  |
| `enable` | `STRING` |  |
| `disable_time` | `BIGINT` |  |
| `creator_id` | `STRING` |  |
| `create_time` | `BIGINT` |  |
| `modifier_id` | `STRING` |  |
| `modify_time` | `BIGINT` |  |
| `ts` | `BIGINT` |  |
| `dr` | `STRING` |  |
| `i18n` | `STRING` |  |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
