# argo_2.ads_jxc_algo_smooth_ordering_multi_round_df

## 来源任务
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_material_recommend_num_di.sql`
- `knowledge/code/de_jxc_smooth_order_feishu_df.py`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | 门店id |
| `shopname` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `recommendnum` | `STRING` | 推荐订货量 |
| `recommendunit` | `STRING` | 开货单位 |
| `recommendunitname` | `STRING` | 开货单位名称 |
| `all_recommend_shipment_kg` | `STRING` | 推荐开货总量 |
| `add_num` | `BIGINT` | 平滑订货量 |
| `add_kg` | `DOUBLE` | 平滑开货总量 |
| `is_open_material` | `STRING` | 是否是智能开货物料 |
| `max_order_date` | `STRING` |  |
| `max_order_num` | `STRING` |  |
| `max_sale_date` | `STRING` |  |
| `max_sale_num` | `STRING` |  |
| `version` | `STRING` | 版本号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
