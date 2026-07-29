# udi.ods_supc_gyl_t_base_organization_hh_df

## 来源任务
- `knowledge/code/ads_algo_gyl_base_organization_day_df.sql`
- `knowledge/code/ads_jxc_inventory_sales_warning_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`
- `knowledge/code/dwd_sap_inventory_deal_mi.py`
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`
- `knowledge/code/dws_chain_algo_history_month_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 自增 |
| `corp_code` | `STRING` | 集团编码 |
| `code` | `STRING` | 编码 |
| `sap_code` | `STRING` | sap编码 |
| `sap_old_code` | `STRING` | sap老编码 |
| `level` | `BIGINT` | 等级 |
| `parent_code` | `STRING` | 上级code |
| `name` | `STRING` | 名称 |
| `short_name` | `STRING` | 简称 |
| `is_take_out` | `STRING` | 是否外卖业务 |
| `platform_company_id` | `STRING` | 财务主体编码 |
| `take_out_code` | `STRING` | 外卖业务绑定组织 |
| `is_display_price` | `BIGINT` | 商品是否显示价格 1是 0否  |
| `has_warehourse_biz` | `BIGINT` | 是否有代仓业务 1是 0否 |
| `shop_type` | `BIGINT` | 门店类型 1自营 2加盟 |
| `region_code` | `STRING` | 区域编码 |
| `region_name` | `STRING` |  |
| `arrival_period` | `BIGINT` | 到货周期（D+0） |
| `arrival_begin_time` | `STRING` | 到货时间段起始时间 |
| `arrival_end_time` | `STRING` | 到货时间段截止时间 |
| `order_end_time` | `STRING` | 截单时间 |
| `customer_category` | `STRING` | 客户类别：WXKH外销客户，NBKH内部客户，CWKH财务客户，YCXKH一次性客户，SQKH社区客户,NXKH内销客户 |
| `is_self_delivery` | `BIGINT` | 是否自提 1是 0否  |
| `is_deleted` | `BIGINT` | 是否有效: 0有效，1：失效 |
| `profit_center_code` | `STRING` | 利润中心 |
| `creator` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `last_modifier` | `STRING` | 最后修改人 |
| `last_modify_time` | `DATETIME` | 最后修改时间 |
| `auto_pot` | `BIGINT` | 自动打锅机;1:是、0:否 |
| `space` | `DECIMAL(38,18)` | 面积 |
| `lan_properties` | `BIGINT` | 用地属性,可选1:商业用地、2:居民用地、3:办公用地、4:商业+居民、5:商业+办公、6:居民+办公、7:混合 |
| `table_count` | `BIGINT` | 桌数 |
| `biz_begin_date` | `DATETIME` | 营业开始时间00:00~24:00 |
| `biz_end_date` | `DATETIME` | 营业结束时间00:00~24:00 |
| `address_type` | `BIGINT` | 选址类型；1：商场店，2:路边店 |
| `province_code` | `STRING` | 门店地址-省 |
| `province_name` | `STRING` | 门店地址-省名称 |
| `city_code` | `STRING` |  |
| `city` | `STRING` | 门店地址-市 |
| `city_name` | `STRING` | 门店地址-市名称 |
| `distrct_code` | `STRING` | 门店地址-区县 |
| `distrct_name` | `STRING` | 门店地址-区县名称 |
| `address` | `STRING` | 详细地址 |
| `shop_status` | `BIGINT` | 门店状态;0:未维护、1:已维护、2:启用、3:停用 |
| `label` | `BIGINT` | 标签;可选成品1:菜门店、0:非成品菜门店 |
| `open_payment` | `BIGINT` | 是否开启在线支付(1:开启,0:关闭) |
| `need_audit` | `BIGINT` | 是否需要审核(1:需要,0不需要) |
| `mini_amount` | `DECIMAL(38,18)` | 最小起订金额 |
| `mini_amount_rule` | `BIGINT` | 最小起订金额规则(1:仅对当日首单生效,2:对每一单都生效) |
| `freight` | `DECIMAL(38,18)` | 运费 |
| `free_freight` | `DECIMAL(38,18)` | 免运费金额 |
| `tenant_code` | `STRING` | 租户编号 |
| `instance_code` | `STRING` | 租户实例编号 |
| `sys_version` | `BIGINT` | 系统版本标识：1-普通开货 2-智能补货 |
| `mail` | `STRING` | 邮箱 |
| `payment_require` | `BIGINT` | 支付要求 1-先款后货 2-货到付款 |
| `is_free_freight` | `BIGINT` | 是否免运费标识 1是 0否 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
