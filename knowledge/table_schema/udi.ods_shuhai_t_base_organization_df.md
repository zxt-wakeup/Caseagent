# udi.ods_shuhai_t_base_organization_df

## 来源任务
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增 |
| `corp_code` | `STRING` | 集团编码 |
| `code` | `STRING` | 编码 |
| `sap_code` | `STRING` | sap编码 |
| `sap_old_code` | `STRING` | sap老编码 |
| `level` | `INT` | 等级 |
| `parent_code` | `STRING` | 上级code |
| `name` | `STRING` | 名称 |
| `short_name` | `STRING` | 简称 |
| `is_take_out` | `STRING` | 是否外卖业务 |
| `platform_company_id` | `STRING` | 财务主体编码 |
| `take_out_code` | `STRING` | 外卖业务绑定组织 |
| `is_display_price` | `INT` | 商品是否显示价格 1是 0否  |
| `has_warehourse_biz` | `INT` | 是否有代仓业务 1是 0否 |
| `shop_type` | `INT` | 门店类型 1自营 2加盟 |
| `region_code` | `STRING` | 区域编码 |
| `region_name` | `STRING` |  |
| `arrival_period` | `INT` | 到货周期（D+0） |
| `arrival_begin_time` | `STRING` | 到货时间段起始时间 |
| `arrival_end_time` | `STRING` | 到货时间段截止时间 |
| `order_end_time` | `STRING` | 截单时间 |
| `customer_category` | `STRING` | 客户类别：WXKH外销客户，NBKH内部客户，CWKH财务客户，YCXKH一次性客户，SQKH社区客户,NXKH内销客户 |
| `is_self_delivery` | `INT` | 是否自提 1是 0否  |
| `is_deleted` | `INT` | 是否有效: 0有效，1：失效 |
| `profit_center_code` | `STRING` | 利润中心 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `TIMESTAMP` | 最后修改时间 |
| `auto_pot` | `INT` | 自动打锅机;1:是、0:否 |
| `space` | `DECIMAL(12,2)` | 面积 |
| `lan_properties` | `INT` | 用地属性,可选1:商业用地、2:居民用地、3:办公用地、4:商业+居民、5:商业+办公、6:居民+办公、7:混合 |
| `table_count` | `INT` | 桌数 |
| `biz_begin_date` | `STRING` | 营业开始时间00:00~24:00 |
| `biz_end_date` | `STRING` | 营业结束时间00:00~24:00 |
| `address_type` | `INT` | 选址类型；1：商场店，2:路边店 |
| `province_code` | `STRING` | 门店地址-省 |
| `province_name` | `STRING` | 门店地址-省名称 |
| `city_code` | `STRING` |  |
| `city` | `STRING` | 门店地址-市 |
| `city_name` | `STRING` | 门店地址-市名称 |
| `distrct_code` | `STRING` | 门店地址-区县 |
| `distrct_name` | `STRING` | 门店地址-区县名称 |
| `address` | `STRING` | 详细地址 |
| `shop_status` | `INT` | 门店状态;0:未维护、1:已维护、2:启用、3:停用 |
| `label` | `INT` | 标签;可选成品1:菜门店、0:非成品菜门店 |
| `open_payment` | `INT` | 是否开启在线支付(1:开启,0:关闭) |
| `need_audit` | `INT` | 是否需要审核(1:需要,0不需要) |
| `mini_amount` | `DECIMAL(12,4)` | 最小起订金额 |
| `mini_amount_rule` | `INT` | 最小起订金额规则(1:仅对当日首单生效,2:对每一单都生效) |
| `freight` | `DECIMAL(10,2)` | 运费 |
| `free_freight` | `DECIMAL(10,2)` | 免运费金额 |
| `tenant_code` | `STRING` | 租户编号 |
| `instance_code` | `STRING` | 租户实例编号 |
| `sys_version` | `INT` | 系统版本标识：1-普通开货 2-智能补货 |
| `mail` | `STRING` | 邮箱 |
| `payment_require` | `INT` | 支付要求 1-先款后货 2-货到付款 |
| `is_free_freight` | `INT` | 是否免运费标识 1是 0否 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
