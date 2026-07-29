# argo_2.scm_stock_task_new

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_incomplete_inventory_details_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `task_name` | `STRING` | 任务名称 |
| `task_code` | `STRING` | 任务编号 |
| `task_code_group` | `STRING` | 任务编号组 |
| `task_type` | `STRING` | 任务类型 |
| `task_type_code` | `STRING` | 任务类型code |
| `task_cycle_id` | `STRING` | 任务周期1,2,3,4,5,6,7 |
| `task_status` | `STRING` | 1:待下发 2:待接取;3:下发失败;4:暂停下发;5:已停止;6:未开始;7:进行中;8:已撤销;9:待复核;10:已完成;11:已超时 |
| `task_begin_time` | `TIMESTAMP` | 任务开始时间 |
| `task_end_time` | `TIMESTAMP` | 任务结束时间 |
| `task_circulate_begin_time` | `TIMESTAMP` | 循环时间开始 |
| `task_circulate_end_time` | `TIMESTAMP` | 循环时间结束 |
| `tdate` | `BIGINT` | t+几 |
| `month_days` | `STRING` | 每月几号,逗号分隔 |
| `before_month_day` | `BIGINT` | 月底前几号 |
| `last_day` | `STRING` | Y:每月最后一天 |
| `operation_code` | `STRING` | 操作人code |
| `operation_name` | `STRING` | 操作人名 |
| `operation_dept` | `STRING` | 操作人职位 |
| `all_store` | `STRING` | 是否全部门店0:全部；1:非全部 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `etl_time` | `BIGINT` | 下发数据版本号 |
| `task_circulate` | `STRING` | EVERYDAY：每天；WEEKLY：每周；MONTHLY：每月 |
| `task_circulate_type` | `STRING` | MANY：多次；ONE：单次 |
| `material_source` | `BIGINT` | 物料来源 0：全部物料 1：智能开货配置物料 2：人工指定门店+物料 |
| `category_status` | `BIGINT` | 是否按照分类下发 0：是 1：否 |
| `kpad_task_name` | `STRING` | kapd_显示任务名称 |
| `pt` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `pt` | `STRING` |  |
