# argo_2.src_scm_sales_order_df

## 来源任务
- `knowledge/code/dwd_argo_revice_collect_date_df.sql`
- `knowledge/code/src_scm_sales_order_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `sales_order_id` | `STRING` | 销售单id |
| `sh_order_id` | `STRING` | 蜀海订单号 |
| `shop_code` | `STRING` | 蜀海门店code |
| `shop_c` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `storage_type` | `STRING` | 分库类型 |
| `type_num` | `BIGINT` | 开货种类数量 |
| `business_type` | `STRING` | 直送类型  ZS 直送 FZS 非直送 |
| `status` | `STRING` | 开货状态，0未成功，1成功 |
| `sh_msg` | `STRING` | 蜀海开货接口返回数据 |
| `creator` | `STRING` | 创建人姓名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `modifier` | `STRING` | 修改人姓名 |
| `modify_time` | `TIMESTAMP` | 修改时间 |
| `ts` | `BIGINT` | 时间戳 |
| `dr` | `STRING` | 删除标记 |
| `task_id` | `BIGINT` | 开货任务id |
| `delivery_date` | `TIMESTAMP` | 交货日期 |
| `replenish_flag` | `STRING` | 补货标识1补货0不补货 |
| `open_goods_type` | `STRING` | 开货类型 |
| `remark` | `STRING` | 备注 |
| `order_source` | `STRING` | 订单单来源 1.kpad 2.海豹 3.开货任务截止定时任务触发 4.智能开货 |
| `storage_name` | `STRING` | 分库名字 |
| `timeout_flag` | `STRING` | 订单是否超时 1超时 0不超时 |
| `fail_reason` | `STRING` | 蜀海整单失败时，记录失败原因 |
| `customer_storage_name` | `STRING` | 自定义分库name |
| `customer_storage_type` | `STRING` | 自定义分库类型code |
| `business_status` | `BIGINT` | 业务状态 |
| `sales_order_name` | `STRING` | 订单名称 |
| `req_json` | `STRING` | 请求json |
| `retry_count` | `BIGINT` | 重试次数 |
| `business_id` | `STRING` | 业务唯一ID |
| `creator_code` | `STRING` | 创建人工号 |
| `modifier_code` | `STRING` | 修改人code |
| `invoke_id` | `BIGINT` | 调度ID |
| `invoke_status` | `BIGINT` | 调度状态 0-调度中,1-已完成 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
