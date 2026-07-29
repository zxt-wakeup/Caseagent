# argo_2.ads_frozen_open_daystock_df

## 来源任务
- `knowledge/code/ads_frozen_open_daystock_df.sql`
- `knowledge/code/ads_frozen_under_logic_order_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `stock_day` | `STRING` | 备货天数 |
| `ds` | `STRING` | 开货日 |
| `recommendnum` | `STRING` | 推荐开货数 |
| `sell_num_avg_begin_inventory` | `STRING` | 销售日期初 |
| `final_date` | `STRING` | 实际可用日 |
| `is_order_day` | `STRING` | 是否开货 |
| `sumsale` | `STRING` | 参考销量和 |
| `rn` | `STRING` | 前推第几个开货日 |
| `real_order` | `STRING` | 实际订货量 |
| `order_type` | `STRING` | 订货类型 |
| `ratio1` | `DOUBLE` | 低估库存推荐偏高，门店实际减量开货 |
| `ratio2` | `DOUBLE` | 高估库存，推荐偏低，门店实际加量开货 |
| `hecha_group` | `STRING` | 类别分组，A:过去两个开货日减量开货；B:过去两个开货日加量，或五个开货日有三个加量 |
| `develiver_date` | `STRING` |  |
| `hs` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `hs` | `STRING` |  |
