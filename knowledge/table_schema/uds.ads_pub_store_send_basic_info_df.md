# uds.ads_pub_store_send_basic_info_df

## 来源任务
- `knowledge/code/dwd_jxc_takeout_order_alarm_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据id |
| `adb_time` | `STRING` | 业务日期 |
| `data_time` | `DATETIME` | 数据时间 |
| `store_type` | `STRING` | 门店类别（大陆、非大陆） |
| `store_code` | `STRING` | 堂食门店编码 |
| `store_name` | `STRING` | 堂食门店名称 |
| `yx_shop_code` | `STRING` | 云徙门店code（主键） |
| `yx_shop_name` | `STRING` | 云徙门店名称 |
| `delivery_dept_name` | `STRING` | 外送部门名称 |
| `manager_region_id` | `STRING` | 管理大区经理ID |
| `manager_region_name` | `STRING` | 管理大区经理姓名 |
| `manager_id` | `STRING` | 门店经理id |
| `manager_name` | `STRING` | 门店经理名称 |
| `wm_manager_region_code` | `STRING` | 外卖区域经理编码 |
| `wm_manager_region_name` | `STRING` | 外卖区域经理 |
| `wm_counselor_code` | `STRING` | 外卖辅导员编码 |
| `wm_counselor_name` | `STRING` | 外卖辅导员 |
| `yx_store_status` | `STRING` | 云徙营业状态（门店状态）（正常、封禁、待审核、整改） |
| `ts_store_status` | `STRING` | 堂食营业状态 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省份 |
| `area_city_name` | `STRING` | 地级市 |
| `city_name` | `STRING` | 城市 |
| `area_level` | `STRING` | 城市级别 |
| `longitude` | `STRING` | 经度 |
| `latitude` | `STRING` | 纬度 |
| `store_telephone` | `STRING` | 订餐电话 |
| `yx_work_time` | `STRING` | 外卖营业时间 |
| `store_close_date` | `STRING` | 堂食闭店日期 |
| `address` | `STRING` | 详细地址 |
| `is_big_hotpot_store` | `STRING` | 是否开通大火锅(火锅租户编号+门店父ID＝【-1】是大火锅门店) |
| `is_small_hotpot_store` | `STRING` | 是否开通小火锅(火锅租户编号+门店父ID≠【-1】是小火锅门店) |
| `is_side_dishes_store` | `STRING` | 是否开通下饭菜(下饭菜租户是下饭菜门店) |
| `etl_time` | `DATETIME` | 增量数据批量写入时间 |
| `kry_shop_code` | `STRING` | 客如云门店code |
| `kry_shop_name` | `STRING` | 客如云门店名称 |
| `meituan_shop_code` | `STRING` | 美团门店code |
| `eleme_shop_code` | `STRING` | 饿了么门店code |
| `myt_shop_code` | `STRING` | 麦芽田门店code |
| `third_shop_code` | `STRING` | 三方门店code(JSON) |
| `delivery_dept_city` | `STRING` | 外送部门名称中城市 |
| `shop_category_code` | `STRING` | 门店经营类型code |
| `shop_category_name` | `STRING` | 门店经营类型名称 |
| `ds` | `STRING` | 分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区 |
