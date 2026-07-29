# udi.ods_supply_td_shop_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_scm_collect_discard_product_rel_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `stand_store_id` | `STRING` | 标准门店ID |
| `store_name` | `STRING` | 门店名称 |
| `prov_id` | `STRING` | 省份ID |
| `prov_name` | `STRING` | 省份名称 |
| `city_id` | `STRING` | 城市ID |
| `city_name` | `STRING` | 城市名称 |
| `logistic_code` | `STRING` | 门店对应的物流中心id |
| `store_owner` | `STRING` | 店经理 |
| `manager_id` | `STRING` | 店经理职员编码 |
| `manager_phone` | `STRING` | 店经理联系电话 |
| `store_type` | `BIGINT` | 门店类型 |
| `del_flag` | `BIGINT` | 删除标识 1删除，0未删除 |
| `version` | `BIGINT` | 版本 |
| `created_by` | `BIGINT` | 创建人 |
| `created_time` | `DATETIME` | 创建时间 |
| `updated_by` | `BIGINT` | 更新人 |
| `updated_time` | `DATETIME` | 更新时间 |
| `logistic_name` | `STRING` | 物流区域名称 |
| `sap_shop_code` | `STRING` | sap门店编码 |
| `ps_code` | `STRING` | ps编码 |
| `sale_status` | `BIGINT` | 营业状态：0营业，1暂停营业（含翻新及其他原因），2永久停业（搬迁），3未开业 |
| `sale_status_name` | `STRING` | 营业状态名称 |
| `nation_name` | `STRING` | 国家 |
| `nation_code` | `STRING` | 国家编码 |
| `overall_dept` | `STRING` | 教练大区 |
| `coach_id` | `STRING` | 教练id |
| `coach_name` | `STRING` | 教练名 |
| `shop_id` | `STRING` | pos门店ID |
| `store_email` | `STRING` | 邮箱 |
| `store_ip` | `STRING` | 门店IP |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
