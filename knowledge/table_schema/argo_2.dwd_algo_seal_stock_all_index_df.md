# argo_2.dwd_algo_seal_stock_all_index_df

## 来源任务
- `knowledge/code/ads_argo_turnove_days_df.sql`
- `knowledge/code/ads_turnover_monitor_df.sql`
- `knowledge/code/de_qbi_dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_algo_seal_stock_all_index_df.sql`
- `knowledge/code/dwd_jxc_store_data_base_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_backfill_df.sql`
- `knowledge/code/dwd_jxc_store_material_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` |  |
| `adb_time` | `STRING` |  |
| `etl_time` | `DATETIME` |  |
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
| `order_data_goods` | `BIGINT` | 订货日期 |
| `is_order_data_goods` | `BIGINT` | 订货日是否开货 |
| `wastage_material_flag` | `INT` | 消耗品标识（1消耗品，0非消耗品） |
| `daily_material_flag` | `INT` | 日配物料标识（1日配，0非日配） |
| `is_distribute_flag` | `INT` | 下发运营标识（1下发，0不下发） |
| `is_status` | `INT` | 数据状态（1正常，0不正常） |
| `simulation_inventory_yy` | `DOUBLE` | 运营理论期初 |
| `simulation_inventory_algo` | `DOUBLE` | 算法理论期初 |
| `simulation_inventory_theory` | `DOUBLE` | 理论期初 |
| `reference_sale` | `DOUBLE` | 参考销量 |
| `day_diff` | `DOUBLE` | 非日配备货天数 |
| `simulation_turnover` | `DOUBLE` | 理论周转天数 |
| `algo_turnover` | `DOUBLE` | 算法周转天数 |
| `yy_turnover` | `DOUBLE` | 运营周转天数 |
| `sale_out` | `DOUBLE` | 销售出库 |
| `sale_out_nondaily` | `DOUBLE` | 非日配销售出库 |
| `sample_statistical` | `INT` | 样本标识（1统计，0不统计） |
| `material_group_id` | `STRING` | 替换物料集 |
| `surplus_available_stock` | `DOUBLE` | 计算时库存 |
| `theory_stock` | `DOUBLE` | 计算日理论库存 |
| `trans_inventory_all_real` | `DOUBLE` | 实时在途 |
| `trans_inventory_today` | `DOUBLE` | 今日在途 |
| `on_the_way_sales_num` | `DOUBLE` | 在途销量 |
| `algo_acceptance` | `INT` | 算法采纳 |
| `yy_acceptance` | `INT` | 运营采纳 |
| `sale_out_calc` | `DOUBLE` | 计算日销售出库 |
| `sales_out_wastage_t1` | `DOUBLE` | T+1日消耗品销售出库 |
| `order_date_recommend_byzt` | `DOUBLE` | 订货日中台推荐量 |
| `simulation_inventory_zt` | `DOUBLE` | 中台理论期初 |
| `zt_turnover` | `DOUBLE` | 中台周转天数 |
| `zt_acceptance` | `INT` | 中台采纳 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
