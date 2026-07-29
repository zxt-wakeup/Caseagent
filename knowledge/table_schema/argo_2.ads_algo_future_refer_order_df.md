# argo_2.ads_algo_future_refer_order_df

## 来源任务
- `knowledge/code/ads_algo_future_refer_order_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `store_code` | `STRING` | 门店编码 |
| `t_one_refer_order` | `DOUBLE` | 单物料T日参考订货 |
| `t1_one_refer_order` | `DOUBLE` | 单物料T+1日参考订货 |
| `t2_one_refer_order` | `DOUBLE` | 单物料T+2日参考订货 |
| `t3_one_refer_order` | `DOUBLE` | 单物料T+3日参考订货 |
| `t4_one_refer_order` | `DOUBLE` | 单物料T+4日参考订货 |
| `t5_one_refer_order` | `DOUBLE` | 单物料T+5日参考订货 |
| `t6_one_refer_order` | `DOUBLE` | 单物料T+6日参考订货 |
| `t7_one_refer_order` | `DOUBLE` | 单物料T+7日参考订货 |
| `t_set_refer_order` | `DOUBLE` | 物料集T日参考订货 |
| `t1_set_refer_order` | `DOUBLE` | 物料集T+1日参考订货 |
| `t2_set_refer_order` | `DOUBLE` | 物料集T+2日参考订货 |
| `t3_set_refer_order` | `DOUBLE` | 物料集T+3日参考订货 |
| `t4_set_refer_order` | `DOUBLE` | 物料集T+4日参考订货 |
| `t5_set_refer_order` | `DOUBLE` | 物料集T+5日参考订货 |
| `t6_set_refer_order` | `DOUBLE` | 物料集T+6日参考订货 |
| `t7_set_refer_order` | `DOUBLE` | 物料集T+7日参考订货 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
