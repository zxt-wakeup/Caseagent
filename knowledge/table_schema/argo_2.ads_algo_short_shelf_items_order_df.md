# argo_2.ads_algo_short_shelf_items_order_df

## 来源任务
- `knowledge/code/ads_algo_short_shelf_items_order_df.sql`
- `knowledge/code/ads_short_shelf_badcase_monitor_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `calc_date` | `STRING` | 计算日 |
| `store_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | pos门店id |
| `material_code` | `STRING` | 物料编码 |
| `city_name` | `STRING` | 城市 |
| `parent_category_id` | `STRING` | 一级分类编码 |
| `category_id` | `STRING` | 二级分类编码 |
| `spec_proportion` | `STRING` | 开货规格 |
| `is_weekend` | `STRING` | 是否周末(周末1，非周末0) |
| `is_holiday` | `STRING` | 是否节假日(节假日1，非节假日0) |
| `is_date_attribute` | `STRING` | 是否高峰(高峰1，低峰0) |
| `leading_time` | `INT` | 备货周期 |
| `day_diff` | `INT` | 非日配备货天数 |
| `sales_days` | `BIGINT` | 售卖天数 |
| `inventory_level` | `STRING` | 库存水位线 |
| `is_order_day` | `STRING` | 今日是否开货 |
| `is_short_sku` | `DOUBLE` | 是否短保品 |
| `is_thaw_time` | `STRING` | 是否解冻品 |
| `sell_num` | `DOUBLE` | T&T+1理论出库数量 |
| `sell_num_avg_today` | `DOUBLE` | T日高低峰参考均销量 |
| `sell_num_avg_tomorrow` | `DOUBLE` | T+1日高低峰参考均销量 |
| `sell_num_avg_after_tomorrow` | `DOUBLE` | T+2日高低峰参考均销量 |
| `sell_num_avg_yesterday` | `DOUBLE` | T-1日高低峰参考均销量 |
| `real_inventory` | `DOUBLE` | 真实库存 |
| `min_target_inventory` | `DOUBLE` | 最小目标库存 |
| `max_target_inventory` | `DOUBLE` | 最大目标库存 |
| `onthewaynum` | `STRING` | 非日配目标库存(基本单位) |
| `inventory_gap_to_min_target` | `DOUBLE` | 距离最小目标库存 |
| `inventory_days_by_avg_today` | `DOUBLE` | 按今日均销量能卖几天 |
| `safe_day` | `INT` | 安全天数 |
| `max_qty` | `DOUBLE` | 近30天最大日出库 |
| `calc_date_real_order_label` | `DOUBLE` | 实际下单量(label) |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `material_base_unit_name` | `STRING` | 基本单位 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
