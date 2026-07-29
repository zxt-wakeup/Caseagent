# udi.src_chain_scm_wf_shelve_shop_common_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 上架门店主键 |
| `shelve_id` | `BIGINT` | 上架信息主键 |
| `market_foreign` | `BIGINT` | 是否国外（供应地区）0:否 1:是 |
| `country_code` | `STRING` | 国家编码 |
| `country_name` | `STRING` | 国家名称 |
| `market_region_code` | `STRING` | 物流中心编码-已废弃不在使用 |
| `market_region_name` | `STRING` | 物流中心名称-已废弃不在使用 |
| `area_code` | `STRING` | 大区编码 |
| `area_name` | `STRING` | 大区名称 |
| `pro_code` | `STRING` | 省份编码 |
| `pro_name` | `STRING` | 省份名称 |
| `city_code` | `STRING` | 城市编码 |
| `city_name` | `STRING` | 城市名称 |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_id` | `STRING` | POS门店ID |
| `manager_id` | `STRING` | 店经理工号 |
| `store_owner` | `STRING` | 店经理名称 |
| `dr` | `BIGINT` | 删除标识 0：正常 1：已删除 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 更新时间 |
| `sap_shop_code` | `STRING` | SAP门店编码 |
| `online_task_status` | `BIGINT` | IPMS门店上架操作状态，0:未上架操作，1：已上架 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
