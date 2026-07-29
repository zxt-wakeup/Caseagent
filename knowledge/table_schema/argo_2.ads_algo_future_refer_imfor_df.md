# argo_2.ads_algo_future_refer_imfor_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_imfor_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `store_code` | `STRING` | 门店编码 |
| `avg_hight_dailysales` | `DOUBLE` | 参考高峰销量 |
| `avg_low_dailysales` | `DOUBLE` | 参考低峰销量 |
| `set_low_goods_arrived` | `DOUBLE` | 物料集合低峰参考订货 |
| `one_low_goods_arrived` | `DOUBLE` | 单物料低峰参考订货 |
| `set_tall_goods_arrived` | `DOUBLE` | 物料集合高峰参考订货 |
| `one_tall_goods_arrived` | `DOUBLE` | 单物料高峰参考订货 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
