# argo_2.src_takeaway_scm_pos_order_consume_di

## 来源任务
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/src_takeaway_scm_pos_order_consume_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | pos门店ID |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_type` | `STRING` | 1 普通菜品 2 锅底 4套餐 |
| `dish_short_code` | `STRING` | 菜品短编码 |
| `sale_manner` | `STRING` | 外卖(take-out)、堂食(hall)、自提(self_lifting) |
| `dish_price` | `STRING` | 菜品销售价格 |
| `order_id` | `STRING` | 关联单据ID |
| `consume_date` | `DATETIME` | 消耗时间 |
| `consume_num` | `STRING` | 消耗数量 |
| `order_uni_code` | `STRING` | 全局唯一订单ID |
| `channel` | `STRING` | 销售渠道（POS、捞点好货）POS_SELL：pos销售 |
| `deal` | `STRING` | 0:处理；1：未处理 |
| `bill_no` | `STRING` | 账单编号 |
| `busi_date` | `STRING` | 结账日志 |
| `bill_dish_type` | `STRING` | 订单菜品类型<br>  枚举值：<br>  1: 菜品<br>  2:锅底<br>  3锅底底料（规格）<br>  4:套餐 |
| `pot_type` | `STRING` | 1: 单锅<br>2: 拼锅<br>4: 四宫格 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `order_uuid` | `STRING` | 扣减唯一标识 |
| `reverse_status` | `BIGINT` | 反结账状态,0:未被反结账,1:已被反结账 |
| `dish_list_detail_id` | `STRING` | 有可能会拆单，同一个orderUniCode会产生两条，此标识唯一 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
