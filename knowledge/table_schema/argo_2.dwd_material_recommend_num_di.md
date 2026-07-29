# argo_2.dwd_material_recommend_num_di

## 来源任务
- `knowledge/code/ads_jxc_algo_smooth_ordering_multi_round_df.sql`
- `knowledge/code/ads_material_recommend_num_di.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_jxc_smooth_ordering_store_date_df.sql`
- `knowledge/code/dwd_material_recommend_num_di.sql`
- `knowledge/code/dws_jxc_algo_smooth_order_kg_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `shopid` | `STRING` | pos的门店id |
| `shopname` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `recommendnum` | `STRING` | 推荐数量 |
| `recommendunit` | `STRING` | 推荐数量单位名称 |
| `recommendunitcode` | `STRING` | 推荐数量单位code |
| `turnunitcode` | `STRING` | 转换单位Code |
| `turnunitname` | `STRING` | 转换单位名称 |
| `sourcecode` | `STRING` | 蜀海物料单位标识 |
| `unitdenominator` | `STRING` | 分母 |
| `unitmolecule` | `STRING` | 分子 |
| `orderdate` | `STRING` | 订货日 |
| `currentdate` | `STRING` | 计算时间 |
| `version` | `STRING` | 版本号 |
| `calc_log` | `STRING` | 日志 |
| `err_log` | `STRING` | 错误日志 |
| `status` | `INT` | 状态(0 无效，1 有效) |
| `business_type` | `STRING` | ZS/FZS |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
