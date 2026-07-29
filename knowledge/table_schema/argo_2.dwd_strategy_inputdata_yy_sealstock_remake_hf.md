# argo_2.dwd_strategy_inputdata_yy_sealstock_remake_hf

## 来源任务
- `knowledge/code/ads_algo_strategy_final_date_df.sql`
- `knowledge/code/dwd_strategy_inputdata_merge_hf.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_sealstock_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id  |
| `shop_name` | `STRING` | 店铺名称  |
| `material_code` | `STRING` | 物料编码  |
| `max_target_inventory` | `STRING` | 最大目标库存  |
| `min_target_inventory` | `STRING` | 最小目标库存  |
| `a_1` | `STRING` | 系数a1  |
| `a_2` | `STRING` | 系数a2  |
| `a_3` | `STRING` | 系数a3  |
| `a_4` | `STRING` | 系数a4  |
| `b_1_1` | `STRING` | 系数b11  |
| `b_1_2` | `STRING` | 系数b12  |
| `b_2_1` | `STRING` | 2.1  |
| `b_2_2` | `STRING` | 2.2  |
| `c_1_1` | `STRING` | 1.1  |
| `c_1_2` | `STRING` | 1.2  |
| `primers_hood_json` | `STRING` |  |
| `upper_coefficients` | `STRING` | 上系数  |
| `lower_coefficient_1` | `STRING` | 下系数1  |
| `lower_coefficient_2` | `STRING` | 下系数2  |
| `lower_coefficient_3` | `STRING` | 下系数3  |
| `lower_coefficients` | `STRING` | 下系数  |
| `upper_coefficient_1` | `STRING` | 系数1  |
| `upper_coefficient_2` | `STRING` | 系数2  |
| `upper_coefficient_3` | `STRING` | 系数3  |
| `round_unit_code` | `STRING` | 单位代码  |
| `round_safe` | `STRING` | 安全库存  |
| `round_threshold` | `STRING` | 阈值  |
| `inventory_level` | `STRING` | 库存级别  |
| `inventory_level_unit` | `STRING` | 库存级别单位  |
| `inventory_level_unit_code` | `STRING` | 库存级别单位代码  |
| `order_num` | `STRING` | 订单数量  |
| `order_type` | `STRING` | 订单类型  |
| `order_num_unit` | `STRING` | 订单数量单位  |
| `order_num_unit_code` | `STRING` | 订单数量单位代码  |
| `_low_peakordercoefficient` | `STRING` | 低峰系数  |
| `_high_peakordercoefficient` | `STRING` | 高蜂系数  |
| `safe_min_cot` | `STRING` | 安全最小库存  |
| `safe_max_cot` | `STRING` | 安全最大库存  |
| `is_deal_busi_day` | `STRING` | 是否处理业务日  |
| `day_nums` | `STRING` | 天数  |
| `special_material_dosage_json` | `STRING` | 特殊物料用量json  |
| `shelf_life` | `STRING` | 保质期  |
| `open_quantity` | `STRING` | 开箱数量  |
| `base_unit_code` | `STRING` | 基本单位代码  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
