# argo_2.ads_mbr_tripartite_coupon_activity_df

## 来源任务
- `knowledge/code/ads_mbr_tripartite_coupon_activity_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `range_type` | `STRING` | 日期维度 |
| `range_date` | `DATETIME` | 业务日期值 |
| `range_value` | `STRING` | 业务日期yyyymmdd |
| `channel` | `STRING` | 渠道 |
| `etl_time` | `DATETIME` | 数据更新时间 |
| `update_status` | `STRING` | 是否更新 |
| `activity_name` | `STRING` | 活动名称原始值 |
| `activity_org` | `STRING` | 活动归属组织，例如增长中心-品牌营销部-运营组 |
| `activity_type` | `STRING` | 活动类型或报名方式，例如门店报名 |
| `activity_detail` | `STRING` | 具体活动名称，例如抖音-170抵200工作日闲时代金券 |
| `store_code` | `STRING` | 映射后的当前门店编码 |
| `pos_store_id` | `STRING` | POS门店ID |
| `store_name` | `STRING` | 映射表门店名称 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `store_nickname` | `STRING` | 店铺别名 |
| `store_no` | `STRING` | 店铺ID |
| `store_city_name` | `STRING` | 门店名称中城市 |
| `template_id` | `STRING` | 券模板ID/三方券模板ID |
| `template_type` | `STRING` | 券模板类型，当前筛选为兑换券 |
| `effective_start_date` | `STRING` | 券模板有效开始日期/yyyymmdd |
| `effective_end_date` | `STRING` | 券模板有效结束日期/yyyymmdd |
| `is_in_coupon_valid_period` | `STRING` | 是否在券有效期内 |
| `package_dish_code` | `STRING` | 套餐商品编码 |
| `package_dish_name` | `STRING` | 套餐商品名称 |
| `package_relate_id` | `STRING` | 套餐关联ID |
| `sell_price` | `DOUBLE` | 售价 |
| `origin_price` | `DOUBLE` | 原价 |
| `coupon_num` | `BIGINT` | 核销券数 |
| `pos_actual_bill_money` | `DOUBLE` | 账单实付金额 |
| `pos_origin_bill_money` | `DOUBLE` | 账单原始金额 |
| `hx_mbr_num` | `BIGINT` | 核销用户数 |
| `hx_pos_num` | `BIGINT` | 核销订单数 |
| `hx_new_mbr` | `BIGINT` | 核销新客 |
| `ch_person_num_30days` | `BIGINT` | 30天促活人数 |
| `ch_person_num_30_90days` | `BIGINT` | 30到90天促活人数 |
| `ch_person_num_90_180days` | `BIGINT` | 90到180天促活人数 |
| `ch_person_num_180days` | `BIGINT` | 180天以上促活人数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
