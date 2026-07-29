# alg_prd.ods_algo_intelligence_characteristics_df

## 来源任务
- `knowledge/code/ads_algo_short_shelf_items_order_df_v1.sql`
- `knowledge/code/ads_algo_short_shelf_items_order_secondly_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `platform_id` | `STRING` | 三方渠道id |
| `platform_name` | `STRING` | 三方渠道名称 |
| `title` | `STRING` | 标题 |
| `event_id` | `STRING` | 三方数据id |
| `event_type` | `STRING` | 事件类型 |
| `show_time` | `STRING` | 时间 |
| `venue_capa` | `STRING` | 场馆容量 |
| `ticket_num` | `STRING` | 运营推荐订货量 |
| `extra` | `STRING` | 附加信息 |
| `venue_name` | `STRING` | 场地名称 |
| `venue_addr` | `STRING` | 场地地址 |
| `venue_province` | `STRING` | 省 |
| `venue_city` | `STRING` | 市 |
| `poi_id` | `STRING` | 该POI_ID |
| `actors` | `STRING` | 艺人信息 |
| `show_status` | `STRING` | 演出状态 |
| `distance_km` | `STRING` | 活动地点和门店距离 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
