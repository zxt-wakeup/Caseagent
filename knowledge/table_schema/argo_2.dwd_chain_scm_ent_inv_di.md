# argo_2.dwd_chain_scm_ent_inv_di

## 来源任务
- `knowledge/code/dwd_chain_scm_ent_inv_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `change_type` | `STRING` | 变更类型 |
| `change_time` | `DATETIME` | 本次盘点变更时间 |
| `busi_date` | `BIGINT` | 业务日期，格式yyyyMMdd |
| `old_amount` | `DOUBLE` | 本次盘点前剩余数量 |
| `new_amount` | `DOUBLE` | 本次盘点后剩余数量 |
| `change_amount` | `DOUBLE` | 本次盘点差值，盘点后数量减盘点前数量 |
| `prev_change_time` | `DATETIME` | 上次跨天盘点时间 |
| `prev_busi_date` | `BIGINT` | 上次跨天盘点业务日期，格式yyyyMMdd |
| `prev_new_amount` | `DOUBLE` | 上次跨天盘点后的剩余数量 |
| `inbound_amount` | `DOUBLE` | 上次跨天盘点到本次盘点之间的入库数量合计，包含开货收货入库和调拨入库 |
| `threshold_amount` | `DOUBLE` | 盘点可信阈值，等于(上次盘点后剩余数量+期间入库数量)*1.5 |
| `check_result` | `STRING` | 盘点可信校验结果：盘点可信、盘点不可信、无上次跨天盘点 |
| `ds` | `STRING` | 分区日期，格式yyyyMMdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期，格式yyyyMMdd |
