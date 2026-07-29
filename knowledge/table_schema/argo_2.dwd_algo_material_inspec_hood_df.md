# argo_2.dwd_algo_material_inspec_hood_df

## 来源任务
- `knowledge/code/ads_check_strategy_log_di.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_jxc_algo_theo_shipment_qty_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 映射物料编码 |
| `avg_hight_dailysales` | `STRING` | 近一周高销 |
| `avg_low_dailysales` | `STRING` | 近一周低销 |
| `max_qty` | `STRING` | 30天最高销量 |
| `open_num_today` | `STRING` | 昨日销量 |
| `date_type_list` | `STRING` | 日期类型 |
| `max_qty_in` | `STRING` | 30天日配最大开货量 |
| `recommend_abnormal_flag` | `STRING` | 异常修正标识 |
| `recommend_diff` | `STRING` | 昨日推荐差值 |
| `learning_about_humanity` | `STRING` |  |
| `inventory_y` | `STRING` | 库存是否可信 |
| `order_real_json` | `STRING` | 近2周下单习惯 |
| `order_real_rate` | `STRING` | 偏好比例 |
| `order_date_real_order` | `STRING` | 偏好下单数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
