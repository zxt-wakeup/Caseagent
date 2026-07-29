# uds.ads_pub_store_basic_df

## 来源任务
- `knowledge/code/ads_forecast_table_monitor_df.sql`
- `knowledge/code/forecast_table_20.sql`
- `knowledge/code/temporary_store_borrow_expire_task_sale_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | UID主键 |
| `adb_time` | `STRING` | 分区字段 |
| `data_time` | `DATETIME` | 数据时间yyyymmdd |
| `store_code` | `STRING` | 门店ID（主键） |
| `store_name` | `STRING` | 店铺名称 |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `zone_id` | `STRING` | PS片区ID |
| `zone_name` | `STRING` | PS片区名称 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `store_nickname` | `STRING` | 店铺别名 |
| `store_no` | `STRING` | 店铺ID |
| `pos_store_id` | `STRING` | POS店主键ID |
| `wis_store_id` | `STRING` | 智慧运营主键ID |
| `mj_store_id` | `STRING` | 美甲店主键ID |
| `dw_store_id` | `STRING` | 数据中台主键ID |
| `latitude` | `STRING` | 纬度 |
| `longitude` | `STRING` | 经度 |
| `time_zone` | `STRING` | 标准时区（如：GMT+8:00） |
| `is_time_diff` | `STRING` | 是否有时差0-没有1-有时差 |
| `store_telephone` | `STRING` | 订餐电话 |
| `store_email` | `STRING` | 邮箱 |
| `coach_id` | `STRING` | 统筹教练id |
| `coach_name` | `STRING` | 统筹教练姓名 |
| `manager_id` | `STRING` | 门店经理id |
| `manager_name` | `STRING` | 门店经理名称 |
| `manager_phone` | `STRING` | 店经理电话 |
| `tabs_num` | `STRING` | 桌子数量 |
| `seat_num` | `BIGINT` | 座位数 |
| `store_old_name` | `STRING` | 曾用名 |
| `store_all_name` | `STRING` | 历史所有店名（含当前） |
| `oa_trial_date` | `STRING` | OA试营业日期 |
| `oa_formal_date` | `STRING` | OA正式营业日期 |
| `bus_open_date` | `STRING` | 营业时间(hh:mi-hh:mi) |
| `formal_open_date` | `STRING` | 门店开业时间 |
| `fmy_name` | `STRING` | 家族信息 |
| `fmy_leader_id` | `STRING` | 家族长ID |
| `fmy_leader_name` | `STRING` | 家族长姓名 |
| `large_area_id` | `STRING` | 大区ID |
| `large_area_name` | `STRING` | 大区名称 |
| `large_area_empid` | `STRING` | 大区经理ID |
| `large_area_empname` | `STRING` | 大区经理姓名 |
| `small_area_empid` | `STRING` | 小区经理ID |
| `small_area_empname` | `STRING` | 小区经理姓名 |
| `store_address` | `STRING` | 详细地址 |
| `store_area_size` | `STRING` | 合同面积 |
| `area_level` | `STRING` | 城市级别 |
| `store_city_name` | `STRING` | 门店名称中城市 |
| `store_ip` | `STRING` | 门店IP |
| `sap_store_id` | `STRING` | SAP门店主键ID |
| `sap_store_name` | `STRING` | SAP门店主键名称 |
| `store_number` | `STRING` | 营业名称（数字） |
| `store_status_code` | `BIGINT` | 营业状态编码 |
| `store_status_name` | `STRING` | 营业状态名称 |
| `etl_time` | `DATETIME` | 数据写入时间 |
| `store_close_date` | `STRING` | 闭店日期 |
| `manager_region_id` | `STRING` | 管理大区经理ID |
| `manager_region_name` | `STRING` | 管理大区经理姓名 |
| `manager_fmy_id` | `STRING` | 管理家族长ID |
| `manager_fmy_name` | `STRING` | 管理家族长姓名 |
| `paygroup_code` | `STRING` | 薪资组编码 |
| `pos_first_date` | `STRING` | 首次有营业桌数日期 |
| `real_seat_num` | `BIGINT` | 实际座位数 |
| `real_tabs_num` | `BIGINT` | 实际桌子数 |
| `sap_store_code` | `STRING` | SAP门店编码 |
| `pro_id` | `STRING` | 省份ID |
| `pro_name` | `STRING` | 省份 |
| `area_city_id` | `STRING` | 地级市ID |
| `area_city_name` | `STRING` | 地级市 |
| `is_compare_store` | `STRING` | 是否可比店门店 |
| `expanded_state` | `STRING` |  |
| `country_code` | `STRING` | 国家编码 |
| `ps_store_code` | `STRING` | ps门店编码 |
| `ps_store_name` | `STRING` | ps门店名称 |
| `tydc_org_code` | `STRING` | 统一订餐机构编码 |
| `mt_store_code` | `STRING` | 美团门店编码 |
| `tmall_store_code` | `STRING` | 天猫门店编码 |
| `ant_store_code` | `STRING` | 蚂蚁门店编码 |
| `dy_store_code` | `STRING` | 抖音门店编码 |
| `first_level_name` | `STRING` | 门店一级分类名称 |
| `gd_store_code` | `STRING` | 高德门店编码 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
