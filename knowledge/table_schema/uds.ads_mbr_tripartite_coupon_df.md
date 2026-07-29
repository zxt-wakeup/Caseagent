# uds.ads_mbr_tripartite_coupon_df

## 来源任务
- `knowledge/code/ads_mbr_tripartite_coupon_activity_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `etl_time` | `DATETIME` | 数据时间 |
| `range_type` | `STRING` | 日期维度 |
| `range_value` | `STRING` | 日期值 |
| `channel` | `STRING` | 渠道 |
| `activity_name` | `STRING` | 活动名称 |
| `store_code` | `STRING` | 门店code |
| `store_name` | `STRING` | 门店名称 |
| `template_id` | `STRING` | 券模板ID |
| `sell_price` | `DOUBLE` | 售价 |
| `origin_price` | `DOUBLE` | 原价 |
| `coupon_num` | `BIGINT` | 核销券数 |
| `pos_actual_bill_money` | `DOUBLE` | 账单实付金额 |
| `pos_origin_bill_money` | `DOUBLE` | 账单原始金额 |
| `hx_mbr_num` | `BIGINT` | 核销用户数 |
| `hx_pos_num` | `BIGINT` | 核销订单数 |
| `hx_new_mbr` | `BIGINT` | 核销新客 |
| `ch_person_num_30days` | `BIGINT` | 30天促活人数 |
| `ch_money_30days` | `DOUBLE` | 30天促活金额 |
| `ch_person_num_30_90days` | `BIGINT` | 30_90天促活人数 |
| `ch_money_30_90days` | `DOUBLE` | 30_90天促活金额 |
| `ch_person_num_90_180days` | `BIGINT` | 90_180天促活人数 |
| `ch_money_90_180days` | `DOUBLE` | 90_180天促活金额 |
| `ch_person_num_180days` | `BIGINT` | 180天以上促活人数 |
| `ch_money_180days` | `DOUBLE` | 180天以上促活金额 |
| `busi_table_num_weight` | `DOUBLE` | 营业桌数_权重 |
| `table_num_assess_weight` | `DOUBLE` | 营业桌数(考核)_权重 |
| `busi_table_cou_weight` | `DOUBLE` | 营业桌数(锅底)_权重 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
