# argo_2.src_t_dish_prepare_store_config

## 来源任务
- `knowledge/code/ads_argo_prepare_offline_workorders_df.sql`
- `knowledge/code/src_t_dish_prepare_store_config.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增主键 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称快照 |
| `group_role_code` | `STRING` | 门店岗位编码 |
| `group_role_name` | `STRING` | 门店岗位名称快照 |
| `sale_start_time` | `STRING` | 销售开始时间（TIME，支持 HH:mm 输入，入库为 HH:mm:ss） |
| `sale_end_time` | `STRING` | 销售结束时间（TIME，支持 HH:mm 输入，入库为 HH:mm:ss） |
| `prepare_start_time` | `STRING` | 备制开始时间（TIME，支持 HH:mm 输入，入库为 HH:mm:ss） |
| `prepare_end_time` | `STRING` | 备制结束时间（TIME，支持 HH:mm 输入，入库为 HH:mm:ss） |
| `break_minutes` | `DECIMAL(38,18)` | 休息时长，单位分钟，支持 1 位小数 |
| `last_import_batch_no` | `STRING` | 最近一次导入批次号 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `create_by` | `STRING` | 创建人 |
| `update_by` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
