# cmdm.dim_pub_store_basic_lite

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 店铺ID（主键） |
| `store_name` | `STRING` | 店铺名称 |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `country_name` | `STRING` | 国家(PS) |
| `country_code` | `STRING` | 国家编码 |
| `province_name` | `STRING` | 省份(PS) |
| `city_name` | `STRING` | 城市(PS) |
| `pro_id` | `STRING` | 省份ID(财务) |
| `pro_name` | `STRING` | 省份(财务) |
| `area_city_id` | `STRING` | 地级市ID(财务) |
| `area_city_name` | `STRING` | 地级市(财务) |
| `store_no` | `STRING` | 店铺ID |
| `pos_store_id` | `STRING` | POS店主键ID |
| `wis_store_id` | `STRING` | 智慧运营主键ID |
| `mj_store_id` | `STRING` | 美甲店主键ID |
| `dw_store_id` | `STRING` | 数据中台主键ID |
| `znrs_store_id` | `STRING` | 智能人事门店ID |
| `store_city_name` | `STRING` | 门店名称中城市 |
| `sap_store_id` | `STRING` | SAP门店主键ID |
| `sap_store_code` | `STRING` | SAP三级编码 |
| `curr_code` | `STRING` | 币种编码 |
| `paygroup_code` | `STRING` | 薪资组编码 |
| `store_nickname` | `STRING` | 门店别名 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
