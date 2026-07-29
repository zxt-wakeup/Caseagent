# argo_2.dwd_algo_theory_stock_df

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_theory_stock_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dwd_jxc_wastage_sales_deviation_forecast_df.sql`
- `knowledge/code/dws_jxc_secondary_replenishment_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店ID |
| `shop_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `inventory_date` | `STRING` | 盘点日期 |
| `set_low_goods_arrived` | `DOUBLE` | 物料集低峰到货 |
| `set_tall_goods_arrived` | `DOUBLE` | 物料集高峰到货 |
| `one_low_goods_arrived` | `DOUBLE` | 单物料低峰到货 |
| `one_tall_goods_arrived` | `DOUBLE` | 单物料高峰到货 |
| `avg_low_dailysales` | `DOUBLE` | 低峰销量 |
| `avg_hight_dailysales` | `DOUBLE` | 高峰销量 |
| `total_real_order` | `DOUBLE` | 盘点日到开货日之间到货量之和 |
| `change_amount` | `DECIMAL(38,18)` | 盘差 |
| `available_stock` | `DECIMAL(38,18)` | 盘点日剩余可用库存 |
| `real_stock` | `DOUBLE` | 计算日实时库存 |
| `final_date` | `STRING` | 实际可用日期 |
| `opendate_inventory_num` | `DOUBLE` | 计算日理论库存 |
| `finaldate_inventory_num` | `DOUBLE` | 实际可用日理论库存 |
| `ro_opendate_inventory_num` | `DOUBLE` | 考虑高峰系数的计算日理论库存 |
| `ro_finaldate_inventory_num` | `DOUBLE` | 考虑高峰系数的实际可用日理论库存 |
| `calculation_type` | `STRING` | 计算类型:0:盘点日库存作为期初计算;1:结果为负数，取倒数第二次的到货为对应日期初 |
| `today` | `STRING` | 计算日 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
