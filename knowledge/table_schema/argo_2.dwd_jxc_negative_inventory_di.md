# argo_2.dwd_jxc_negative_inventory_di

## 来源任务
- `knowledge/code/ads_jxc_negative_inventory_alarm.py`
- `knowledge/code/dwd_jxc_negative_inventory_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 一级类目名称 |
| `category_name` | `STRING` | 二级类目名称 |
| `is_open_material` | `STRING` | 蜀海当前是否可开货 |
| `direct_delivery_open_status` | `STRING` | 直送当前是否可开货 |
| `if_open` | `STRING` | 是否智能开货物料 |
| `recent_ship_num` | `DOUBLE` | 最近一次开货的交货日期对应的订单数量 |
| `recent_delivery_date` | `STRING` | 最近一次开货的交货日期 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `material_unit` | `STRING` | 物料单位 |
| `available_stock` | `DOUBLE` | 告警时点可用库存 |
| `create_time` | `DATETIME` | 库存快照创建时间 |
| `update_time` | `DATETIME` | 库存快照更新时间 |
| `alarm_time` | `DATETIME` | 告警时间 |
| `first_negative_deduction_record` | `STRING` | 导致库存首次由非负变负的扣减流水 JSON |
| `ds` | `STRING` | 业务日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期分区 |
