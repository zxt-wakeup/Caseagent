# udi.src_ipms_wf_task_record_detail_di

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `company_id` | `STRING` | 商户id |
| `task_record_id` | `STRING` | 关联任务表主键id |
| `relate_id` | `STRING` | 菜品关联id |
| `status` | `STRING` | 任务状态0-待执行; 1-失败; 2-成功; 3-启动; 4-暂停; 5-停止 |
| `ts` | `BIGINT` | 时间戳 |
| `dr` | `STRING` | 删除标识 |
| `detail_type` | `STRING` | 具体任务类型 |
| `detail_st` | `STRING` | 是否组装报文0否1是 |
| `remark` | `STRING` | 备注 |
| `creator_id` | `STRING` | 创建人 |
| `create_time` | `BIGINT` | 创建时间 |
| `modifier_id` | `STRING` | 修改人 |
| `modify_time` | `BIGINT` | 修改时间 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `DATETIME` | 增量数据批量写入时间 |
| `dish_code` | `STRING` | 菜品编码 |
| `shop_id` | `STRING` | 门店 shop_id |
| `effect_time` | `BIGINT` | 生效时间 |
| `version` | `INT` | 兼容历史使用，4走本次改版 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
