# uds.ads_mbr_dish_coupon_template_info_df

## 来源任务
- `knowledge/code/ads_mbr_tripartite_coupon_activity_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 数据时间 |
| `template_id` | `STRING` | 券批次id |
| `template_name` | `STRING` | 券批次名称 |
| `template_unified_name` | `STRING` | 券批次统一名称（仅供参考） |
| `person_cou` | `STRING` | 就餐人数分类（仅供参考） |
| `template_note` | `STRING` | 券批次注释 |
| `item_code` | `STRING` | 菜品编码 |
| `item_name` | `STRING` | 菜品名称 |
| `dish_name` | `STRING` | 菜品名称-关联菜品维表 |
| `dish_type_name` | `STRING` | 菜品分类 |
| `effective_start_time` | `DATETIME` | 有效期开始时间 |
| `effective_end_time` | `DATETIME` | 有效期结束时间 |
| `effective_range` | `STRING` | 有效期 |
| `template_status` | `STRING` | 状态（已失效、未开始、进行中、已结束等） |
| `template_creator` | `STRING` | 创建人 |
| `template_create_time` | `DATETIME` | 创建时间 |
| `template_update_time` | `DATETIME` | 修改时间 |
| `channel` | `STRING` | 渠道（抖音,快手,天猫,支付宝,美团等；其余名称其他） |
| `template_type` | `STRING` | 优惠券类型（代金券,兑换券,满减券） |
| `no_use_week` | `STRING` | 不可用周 |
| `no_use_date_list` | `STRING` | 指定不可用日期 |
| `no_use_week_day_list` | `STRING` | 周不可用日期 |
| `no_use_day_all_list` | `STRING` | 全不可用日期 |
| `use_day_all_list` | `STRING` | 可用日期 |
| `use_time_range` | `STRING` | 使用时间段 |
| `use_days` | `BIGINT` | 可用天数 |
| `use_sell_days` | `BIGINT` | 售卖天数（如未结束，按截止统计日计算） |
| `store_name_list` | `STRING` | 可用门店名称 |
| `store_count` | `BIGINT` | 可用门店数（全部门店为 -1） |
| `region_name_list` | `STRING` | 可用大区 |
| `region_count` | `BIGINT` | 可用大区数（全部大区为 -1） |
| `use_day_week` | `STRING` | 可用日-星期几 |
| `use_date_holiday` | `STRING` | 可用日-节假日（仅供参考-法定节假日） |
| `use_meal_time_period` | `STRING` | 可用日-餐段（同大陆分时段日报） |
| `dish_price` | `DOUBLE` | 商品划线家（仅有套餐） |
| `dish_cost` | `DOUBLE` | 商品成本（仅有套餐） |
| `pay_amount` | `DOUBLE` | 商品实付价（仅有套餐） |
| `profit` | `DOUBLE` | 商品毛利（仅有套餐） |
| `unified_item_code` | `STRING` | 统一商品编码-业务维护 |
| `sell_channel` | `STRING` | 售卖渠道-业务维护 |
| `ip_artist_activity_name` | `STRING` | IP/艺人活动名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
