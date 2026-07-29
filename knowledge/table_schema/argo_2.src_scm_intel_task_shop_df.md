# argo_2.src_scm_intel_task_shop_df

## 来源任务
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/src_scm_intel_task_shop_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键ID |
| `task_id` | `BIGINT` | 任务实例ID |
| `task_group_id` | `BIGINT` | 任务组ID |
| `task_no` | `STRING` | 任务实例编号 |
| `task_group_no` | `STRING` | 任务组编号 |
| `task_group_shop_id` | `BIGINT` | 任务组门店快照ID |
| `shop_id` | `STRING` | 门店ID |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `brand_id` | `STRING` | 品牌ID |
| `brand_name` | `STRING` | 品牌名称 |
| `reporter_id` | `STRING` | 提报人工号/ID |
| `reporter_name` | `STRING` | 提报人姓名 |
| `reporter_role_code` | `STRING` | 提报人岗位编码 |
| `reporter_role_name` | `STRING` | 提报人岗位名称 |
| `task_status` | `BIGINT` | 1待开始 2进行中 3已完成 4已过期 5已撤销 |
| `task_start_time` | `TIMESTAMP` | 任务开始时间 |
| `task_end_time` | `TIMESTAMP` | 任务结束时间 |
| `first_submit_at` | `TIMESTAMP` | 首次提交时间 |
| `completed_at` | `TIMESTAMP` | 完成时间 |
| `expired_at` | `TIMESTAMP` | 过期时间 |
| `created_at` | `TIMESTAMP` | 创建时间 |
| `updated_at` | `TIMESTAMP` | 更新时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
