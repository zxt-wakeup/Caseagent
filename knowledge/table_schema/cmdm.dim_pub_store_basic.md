# cmdm.dim_pub_store_basic

## 来源任务
- `knowledge/code/ads_algo_gyl_base_organization_day_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_num_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_alg_table_hour_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID（主键） |
| `store_name` | `STRING` | 店铺名称 |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `zone_id` | `STRING` | PS片区ID |
| `zone_name` | `STRING` | PS片区名称 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `store_nickname` | `STRING` | 店铺别名 |
| `store_no` | `STRING` | 店铺ID（统一订餐系统编码） |
| `pos_store_id` | `STRING` | POS店主键ID |
| `wis_store_id` | `STRING` | 智慧运营主键ID |
| `mj_store_id` | `STRING` | 美甲店主键ID |
| `dw_store_id` | `STRING` | 数据中台主键ID(勿使用，该字段不维护) |
| `etl_date` | `STRING` | 清洗日期 |
| `latitude` | `STRING` | 纬度 |
| `longitude` | `STRING` | 经度 |
| `time_zone` | `STRING` | 标准时区（如：GMT+8:00） |
| `is_time_diff` | `STRING` | 是否有时差0-没有1-有时差 |
| `paygroup_code` | `STRING` | 薪资组编码 |
| `store_telephone` | `STRING` | 订餐电话 |
| `store_email` | `STRING` | 邮箱 |
| `coach_id` | `STRING` | 统筹教练id |
| `coach_name` | `STRING` | 统筹教练姓名 |
| `manager_id` | `STRING` | 门店经理id |
| `manager_name` | `STRING` | 门店经理名称 |
| `manager_phone` | `STRING` | 店经理电话 |
| `seat_num` | `BIGINT` | 座位数 |
| `tabs_num` | `BIGINT` | 桌子数量 |
| `store_old_name` | `STRING` | 曾用名 |
| `store_all_name` | `STRING` | 历史所有店名（含当前） |
| `oa_trial_date` | `STRING` | OA试营业日期 |
| `oa_formal_date` | `STRING` | OA正式营业日期 |
| `bus_open_date` | `STRING` | 营业时间(hh:mi-hh:mi) |
| `formal_open_date` | `STRING` | 门店开业时间 |
| `bak_1` | `STRING` | 备用字段 |
| `bak_2` | `STRING` | 备用字段 |
| `bak_3` | `STRING` | 备用字段 |
| `bak_4` | `STRING` | 备用字段 |
| `bak_5` | `STRING` | 备用字段 |
| `bak_6` | `STRING` | 备用字段 |
| `bak_7` | `STRING` | 备用字段 |
| `bak_8` | `STRING` | 备用字段 |
| `bak_9` | `STRING` | 备用字段 |
| `store_address` | `STRING` | 详细地址 |
| `store_area_size` | `STRING` | 合同面积 |
| `area_level` | `STRING` | 城市级别 |
| `store_city_name` | `STRING` | 门店名称中城市 |
| `store_ip` | `STRING` | 门店IP |
| `sap_store_id` | `STRING` | SAP门店主键ID |
| `sap_store_name` | `STRING` | SAP门店主键名称(暂时废弃) |
| `store_number` | `STRING` | 营业名称（数字） |
| `store_status_code` | `BIGINT` | 营业状态编码 |
| `store_status_name` | `STRING` | 营业状态名称 |
| `pos_first_date` | `STRING` | 首次有营业桌数日期 |
| `store_close_date` | `STRING` | 闭店日期 |
| `manager_region_id` | `STRING` | 管理大区经理ID |
| `manager_region_name` | `STRING` | 管理大区经理姓名 |
| `manager_fmy_id` | `STRING` | 管理家族长ID |
| `manager_fmy_name` | `STRING` | 管理家族长姓名 |
| `curr_code` | `STRING` | 币种编码 |
| `sap_store_code` | `STRING` | SAP门店编码 |
| `bak2` | `STRING` | 备用字段2 |
| `real_seat_num` | `BIGINT` | 实际座位数 |
| `real_tabs_num` | `BIGINT` | 实际桌子数 |
| `bed_num` | `BIGINT` | 门店床位数 |
| `bak3` | `BIGINT` | 备用字段3 |
| `znrs_store_id` | `STRING` | 智能人事门店ID |
| `pro_id` | `STRING` | 省份ID |
| `pro_name` | `STRING` | 省份 |
| `area_city_id` | `STRING` | 地级市ID |
| `area_city_name` | `STRING` | 地级市 |
| `country_code` | `STRING` | 国家编码 |
| `before_trans_tabs_num` | `STRING` | 改造前餐位数 |
| `ps_store_code` | `STRING` | ps门店编码 |
| `ps_store_name` | `STRING` | ps门店名称 |
| `tydc_org_code` | `STRING` | 统一订餐机构编码 |
| `mt_store_code` | `STRING` | 美团门店编码 |
| `tmall_store_code` | `STRING` | 天猫门店编码 |
| `ant_store_code` | `STRING` | 蚂蚁门店编码 |
| `dy_store_code` | `STRING` | 抖音门店编码 |
| `gd_store_code` | `STRING` | 高德门店编码 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
