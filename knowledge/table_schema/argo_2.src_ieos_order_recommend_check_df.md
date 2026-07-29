# argo_2.src_ieos_order_recommend_check_df

## 来源任务
- `knowledge/code/dwd_seal_stock_check_trans_df.sql`
- `knowledge/code/src_ieos_order_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键ID |
| `check_group_id` | `STRING` | 核查ID |
| `version` | `STRING` | 版本 |
| `parent_category_id` | `STRING` | 分类编码 |
| `parent_category_name` | `STRING` | 分类名称 |
| `check_status` | `BIGINT` | 核查状态 0:待核查、1:部分核查、2:已核查 |
| `task_status` | `BIGINT` | 任务状态 0:待下发、1:下发中、2:已下发 |
| `last_upload_user` | `STRING` | 最近上传人 |
| `last_upload_time` | `TIMESTAMP` | 最近上传时间 |
| `last_upload_oss` | `STRING` | 最近上传文件 |
| `last_upload_count` | `BIGINT` | 最近上传数量 |
| `check_count` | `BIGINT` | 核查物料数量 |
| `last_push_user` | `STRING` | 最近下发人 |
| `last_push_time` | `TIMESTAMP` | 最近下发时间 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `start_time` | `TIMESTAMP` | 任务开始时间 |
| `end_time` | `TIMESTAMP` | 任务结束时间 |
| `last_upload_compute_json` | `STRING` | 最近上传结果 |
| `check_type` | `STRING` | 核查类型 NORMAL_ORDER：正常订单，EARLY_ORDER：早截单订单 |
| `material_group_type` | `BIGINT` | Excel模板类型 |
| `last_upload_fail_count` | `BIGINT` | 最近上传失败数量 |
| `business_version` | `BIGINT` | 版本类型 1：VERSION_1，2：VERSION_2 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
