# argo_2.ods_ipms_dish_audit_record_df

## 来源任务
- `knowledge/code/dwd_staging_jxc_yq_dish_off_df.py`
- `knowledge/code/dwd_staging_jxc_yq_dish_on_df.py`
- `knowledge/code/ods_ipms_dish_audit_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `order_id` | `STRING` | 订单号 |
| `section_key` | `STRING` |  |
| `section_value` | `STRING` |  |
| `version` | `BIGINT` | 版本 |
| `create_by` | `STRING` |  |
| `update_by` | `STRING` |  |
| `create_time` | `TIMESTAMP` |  |
| `update_time` | `TIMESTAMP` |  |
| `data_state` | `BIGINT` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
