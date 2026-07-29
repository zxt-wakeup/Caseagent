<!-- generated-from-code-ddl -->
# `udi_dev.src_ikms_ckms_sh_send_bill_di`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/dwd_algo_ikms_material_truns_invertory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `sh_send_bill_code` | `STRING` | 蜀海配送单号 |
| `send_plan_id` | `BIGINT` | 合并后的配送计划单id |
| `send_status` | `STRING` | 配送状态 1、待发运；2、已发运；3、已收货 |
| `send_driver` | `STRING` | 配送司机 |
| `send_phone` | `STRING` | 配送司机联系电话 |
| `send_platenumber` | `STRING` | 车牌号 |
| `shipments_time` | `DATETIME` | 发货时间 |
| `del_flag` | `STRING` | 是否删除 |
| `tenant_id` | `BIGINT` | 租户id |
| `dept_id` | `BIGINT` | 工厂id |
| `ts` | `BIGINT` | 时间戳 |
| `creator_id` | `STRING` | 创建人 |
| `create_time` | `BIGINT` | 创建时间 |
| `modifier_id` | `STRING` | 更新人 |
| `modify_time` | `BIGINT` | 更新时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
