# argo_2.ads_frozen_under_logic_order_df

## 来源任务
- `knowledge/code/ads_frozen_under_logic_order_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shopid` | `STRING` | 门店id |
| `material_code` | `STRING` | 物料编码 |
| `store_code` | `STRING` | 门店编码 |
| `today_refer_order_sum` | `STRING` | 今天对应的实际可用日下的备货天数的参考订货合计 |
| `recommendnum` | `STRING` | 推荐订货量 |
| `hecha_group` | `STRING` | 分组 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
