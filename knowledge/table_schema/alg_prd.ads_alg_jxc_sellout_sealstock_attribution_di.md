# alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di

## 来源任务
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_main_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 沽清日期 |
| `manager_region_name` | `STRING` | 大区经理 |
| `prov_name` | `STRING` | 省份 |
| `city_name` | `STRING` | 城市 |
| `store_name` | `STRING` | 门店名称 |
| `store_code` | `STRING` | 门店编码 |
| `buss_status_descr` | `STRING` | 营业状态 |
| `dish_type_name1` | `STRING` | 菜品大类 |
| `dish_type_name2` | `STRING` | 菜品小类 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `employ_name` | `STRING` | 操作人 |
| `create_time` | `STRING` | 创建时间 |
| `cancle_time` | `STRING` | 取消时间 |
| `shop_close_pici` | `STRING` | 门店结束营业批次 |
| `igno_gongyinglian` | `STRING` | 是否剔除供应链逻辑 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_name` | `STRING` | 物料分类 |
| `category_name` | `STRING` | 物料子类名称 |
| `storage_mode_label` | `STRING` | 存储模式标签 |
| `bus_open_date` | `STRING` | 营业时间 |
| `adb_time_sub_2` | `STRING` | 沽清日期减2 |
| `adb_time_add_1` | `STRING` | 沽清日期加1 |
| `beginning_inventory_hc_adb_time` | `DOUBLE` | 期初库存_沽清日期 |
| `recommendnum_hc_adb_time` | `DOUBLE` | 推荐数量_沽清日期 |
| `sell_num_low_hc_adb_time` | `DOUBLE` | 低峰销售数量_沽清日期 |
| `sell_num_hight_hc_adb_time` | `DOUBLE` | 高峰销售数量_沽清日期 |
| `sell_num_avg_today_hc_adb_time` | `DOUBLE` | 参考销量_沽清日期 |
| `change_amount_hc_adb_time` | `DOUBLE` | 盘亏数量_沽清日期 |
| `real_inventory_hc_adb_time` | `DOUBLE` | 实时库存_沽清日期 |
| `material_replace_code_hc_adb_time` | `STRING` | 物料集编码 |
| `real_inventory_hc_adb_time_add_1` | `DOUBLE` | 实时库存_沽清日期加1 |
| `date_str` | `STRING` | 最近开货日 |
| `real_order_order_date` | `STRING` | 开货量_最近开货日 |
| `qty_adb_time` | `DOUBLE` | 实际销量_沽清日期 |
| `recommendnum_order_date` | `DOUBLE` | 推荐数量_最近开货日 |
| `shop_order_type` | `STRING` | 店铺订单类型 |
| `final_date_order_date` | `STRING` | 实际可用日期_最近开货日 |
| `qty_adb_time_add_1` | `DOUBLE` | 实际销量_沽清日期加1 |
| `onthewaynum_adb_time_add_1` | `DOUBLE` | 在途库存_沽清日期加1 |
| `dish_off_status` | `STRING` | 菜品下架状态(沽清日后7天) |
| `dish_list` | `STRING` | 物料对应其他菜品列表 |
| `dish_cnt` | `BIGINT` | 物料对应其他菜品数量 |
| `task_start_dt` | `STRING` | 促销活动日期 |
| `dish_on_status` | `STRING` | 菜品上架状态(沽清日前3天) |
| `is_sa` | `STRING` | 是否SA品 |
| `real_ship_num` | `DOUBLE` | 交货日为沽清日且次日11点前收货数量 |
| `qty_final_date_adb_time` | `DOUBLE` | 实际可用日到沽清日到实际销量 |
| `onthewaynum_date_str_adb_time` | `DOUBLE` | 在途库存_最近开货日_沽清日期 |
| `reason_level_1` | `STRING` | 沽清一级原因 |
| `reason_level_2` | `STRING` | 沽清二级原因 |
| `order_date_recommend_byyy` | `STRING` | 订货日运营推荐量 |
| `other_json_col` | `STRING` | 扩展字段 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
