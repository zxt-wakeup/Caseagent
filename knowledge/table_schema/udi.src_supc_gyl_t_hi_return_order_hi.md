# udi.src_supc_gyl_t_hi_return_order_hi

## 来源任务
- `knowledge/code/dwd_jxc_material_sales_abnormal_deviation_analysis_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `apply_code` | `STRING` | 申请单号 |
| `return_code` | `STRING` | 退货单号-交付回传 |
| `order_code` | `STRING` | 订单号 |
| `return_status` | `STRING` | 退货状态，字典表 |
| `corp_code` | `STRING` | 集团编码 |
| `customer_code` | `STRING` | 客户编码 |
| `return_owner` | `STRING` | 退货主体 |
| `creator` | `STRING` |  |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `last_modifier` | `STRING` | 更新人 |
| `last_modifier_time` | `TIMESTAMP` |  |
| `create_user_mobile` | `STRING` | 退货手机号 |
| `remark` | `STRING` | 备注-问题描述 |
| `audit_opinion` | `STRING` | 审核意见 |
| `return_time` | `TIMESTAMP` | 退货时间 |
| `return_source` | `STRING` | 售后单来源 |
| `expand_json` | `STRING` | 扩展字段 json |
| `customer_name` | `STRING` |  |
| `return_sales_source` | `STRING` | 退货单来源：PC \| IMPORT(代客下单) |
| `archived` | `BIGINT` | 0表示删除，1表示正常 |
| `cooperate_business_id` | `STRING` | 合作业务主体编码 |
| `cooperate_business_name` | `STRING` | 合作业务主体名称 |
| `cooperate_business_type` | `STRING` | 合作业务主体类型 |
| `cooperate_company_id` | `STRING` | 合作公司编码 |
| `cooperate_company_name` | `STRING` | 合作公司名称 |
| `third_order_code` | `STRING` | 第三方退货单号 |
| `tenant_code` | `STRING` | 租户编码 |
| `instance_code` | `STRING` | 实例编码 |
| `supply_tenant_code` | `STRING` | 供货方租户编号 |
| `supply_instance_code` | `STRING` | 供货方租户实例编号 |
| `sap_voucher_code` | `STRING` | SAP凭证 |
| `city` | `STRING` | 城市编码 |
| `city_name` | `STRING` | 城市名称 |
| `sign_for_config` | `STRING` | 签收配置（01-客户签收，02-诚信签收，03运链签收，04-电子签收） |
| `sign_status` | `STRING` | 签署状态:WAIT_CREATE-待生成,WAIT_SIGN-待签署,SIGNED-已签署 |
| `contract_id` | `STRING` | 合同id |
| `order_type` | `STRING` | 退货类型 QUANTITY_ADJUST_ORDER：数量调账订单，SALE_RETURN：销售退货单"） |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
