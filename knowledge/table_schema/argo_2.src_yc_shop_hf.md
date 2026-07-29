# argo_2.src_yc_shop_hf

## 来源任务
- `knowledge/code/ads_alg_ieos_marketing_calendar_item_di.sql`
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/ads_yq_store_table_min_max_df.sql`
- `knowledge/code/dwd_dish_new_final_df.sql`
- `knowledge/code/dwd_forecast_dish_package_new_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_ratio_basedata_df.sql`
- `knowledge/code/dwd_jxc_dish_off_df.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/src_yc_shop_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键id |
| `shop_code` | `STRING` | 编码 |
| `shop_name` | `STRING` | 名称 |
| `show_name` | `STRING` | 对外名称 |
| `group_code` | `STRING` | 集团编码 |
| `brand_code` | `STRING` | 品牌编码 |
| `status` | `STRING` | 营业状态 |
| `parent_shop_code` | `STRING` | 父店code |
| `shop_contact_phone` | `STRING` | 门店联系电话 |
| `nation_code` | `STRING` | 国家编码 |
| `prov_code` | `STRING` | 省编码 |
| `city_code` | `STRING` | 市编码 |
| `address` | `STRING` | 详细地址 |
| `detail_address` | `STRING` | 详细地址 |
| `ps_code` | `STRING` | psCode |
| `ps_code_path` | `STRING` | psCode全路径 |
| `sap_code` | `STRING` | sap门店编码 |
| `pos_id` | `STRING` | posId |
| `company_code` | `STRING` | 公司编码 |
| `source_code` | `STRING` | 渠道来源 ONEMEAL:逸餐  PS:PS档案 |
| `operational_model` | `STRING` | 运营模式 |
| `revenue_shop` | `BIGINT` | 是否创收门店 0:否 1:是 |
| `state` | `BIGINT` | 逻辑删除状态，1正常，0逻辑删除 |
| `attributes` | `STRING` | 扩展信息 |
| `remark` | `STRING` | 备注 |
| `version` | `BIGINT` | 数据版本号 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_by` | `STRING` | 创建人 |
| `update_time` | `DATETIME` | 修改时间 |
| `update_by` | `STRING` | 修改人 |
| `detail_address1` | `STRING` |  |
| `province_name` | `STRING` |  |
| `city_name` | `STRING` |  |
| `district` | `STRING` | 区/县 |
| `region_code` | `STRING` | 所有区域code |
| `time_zone` | `STRING` | 时区 |
| `deliver_shop` | `BIGINT` | 是否外卖店 0 否，1 是 |
| `shop_server_ip` | `STRING` | 门店ip |
| `trial_business_date` | `DATETIME` | 试营业时间 |
| `official_business_date` | `DATETIME` | 营业时间 |
| `close_business_date` | `DATETIME` | 闭店时间 |
| `shop_email` | `STRING` | 门店邮箱 |
| `manager_report_dept_id` | `STRING` | 管报三级部门id |
| `third_party_shop` | `STRING` | 三方门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
