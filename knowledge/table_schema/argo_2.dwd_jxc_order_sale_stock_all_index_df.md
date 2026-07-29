# argo_2.dwd_jxc_order_sale_stock_all_index_df

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_inspec_hood_df.sql`
- `knowledge/code/dwd_algo_material_order_num_df.sql`
- `knowledge/code/dwd_algo_material_recommend_abnormal_flag_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_algo_material_strategy_optimize_df.sql`
- `knowledge/code/dwd_algo_recommend_learning_about_humanity_df.sql`
- `knowledge/code/dwd_jxc_order_sale_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_name` | `STRING` | 门店名称 |
| `store_code` | `STRING` | 中台门店编码 |
| `shop_id` | `STRING` | pos门店编码 |
| `sap_store_id` | `STRING` | sap门店编码 |
| `customer_code` | `STRING` | 蜀海门店编码 |
| `country_name` | `STRING` | 国家 |
| `province_name` | `STRING` | 省 |
| `city_name` | `STRING` | 市 |
| `manager_region_name` | `STRING` | 大区 |
| `store_type` | `STRING` | 大陆/非大陆 |
| `store_status_name` | `STRING` | 营业状态 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 物料父类名称 |
| `parent_category_id` | `STRING` | 物料父类编码 |
| `category_name` | `STRING` | 物料子类名称 |
| `category_id` | `STRING` | 物料父类编码 |
| `storage_mode_label` | `STRING` | 温区 |
| `material_base_unit_name` | `STRING` | 基本单位名称 |
| `material_base_unit_code` | `STRING` | 基本单位编码 |
| `is_abc` | `STRING` | ABC标签 |
| `rel_status` | `INT` | 蜀海是否可开货 |
| `dish_information` | `STRING` | 物料对应菜品信息 |
| `is_weekend` | `INT` | 是否周末 |
| `is_holiday` | `INT` | 是否节假日 |
| `is_recommend` | `INT` | 是否配置自动开货 |
| `is_hx` | `INT` | 是否核查（未启用，默认2） |
| `forecast` | `STRING` | 物料预测数据 |
| `version` | `STRING` | 推荐订货数版本号 |
| `recommendnum` | `DOUBLE` | 推荐订货数 |
| `real_order` | `DOUBLE` | 实际下单数 |
| `inventory` | `DOUBLE` | 海豹系统门店库存（12点） |
| `sap_deal_inventory` | `DOUBLE` | sap大盘推导库存（12点） |
| `inventory_count_change_amount` | `DOUBLE` | 盘查数 |
| `avg_hight_dailysales` | `DOUBLE` | 高峰均值 |
| `avg_low_dailysales` | `DOUBLE` | 低峰均值 |
| `sell_max_30` | `DOUBLE` | 近30天最大销量 |
| `add_order_goods` | `DOUBLE` | 门店收货入库 |
| `reduce_sale_out` | `DOUBLE` | 销售出库 |
| `collect_out` | `DOUBLE` | T领用出库 |
| `order_date_recommend` | `DOUBLE` | 订货日推荐订货数 |
| `order_date_real_order` | `DOUBLE` | 订货日实际下单数 |
| `simulation_inventory` | `DOUBLE` | 理论期初库存（12点） |
| `avg_sale` | `DOUBLE` | 近7日均销售 |
| `order_data` | `STRING` | 订货日 |
| `order_date_recommend_byyy` | `DOUBLE` | 订货日运营推荐量 |
| `recommend_byyy` | `DOUBLE` | 运营推荐量 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
