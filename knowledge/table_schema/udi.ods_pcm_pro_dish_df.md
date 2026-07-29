# udi.ods_pcm_pro_dish_df

## 来源任务
- `knowledge/code/ads_mbr_tripartite_coupon_activity_df.sql`
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | ID |
| `company_id` | `STRING` | 商户ID |
| `shop_id` | `STRING` | 门店ID |
| `dish_name` | `STRING` | 菜品名称 |
| `quick_code` | `STRING` | 助记码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_short_code` | `STRING` | 菜品短编码 |
| `introduction` | `STRING` |  |
| `dish_type_relate_id` | `STRING` | 所属菜品分类ID |
| `print_out_type_id` | `STRING` | 打印分类ID |
| `is_remark` | `STRING` | 是否备注 |
| `is_practice` | `STRING` | 是否做法 |
| `is_taste` | `STRING` | 是否口味 |
| `is_weigh` | `STRING` | 是否称重 |
| `is_current_dish` | `STRING` | 时价菜 |
| `enable_bi` | `STRING` | 启用状态 |
| `unit` | `STRING` | 单位 |
| `dish_type` | `BIGINT` | 1 普通菜品 2 锅底 3套餐 |
| `combo_dish_price` | `DECIMAL(38,18)` | 菜品价格 |
| `combo_member_price` | `DECIMAL(38,18)` | 会员价格 |
| `consumption_rate` | `DECIMAL(38,18)` | 消费税率 |
| `image_path_big` | `STRING` | 菜品图片大 |
| `image_path_middle` | `STRING` | 菜品图片中 |
| `image_path_small` | `STRING` | 菜品图片小 |
| `description` | `STRING` | 详细说明 |
| `version` | `BIGINT` | 版本号 |
| `create_time` | `BIGINT` | 创建时间 |
| `creator_id` | `STRING` | 创建人ID |
| `modify_time` | `BIGINT` | 修改时间 |
| `modifier_id` | `STRING` | 修改人ID |
| `start_time` | `BIGINT` | 生效时间 |
| `stop_time` | `BIGINT` | 失效时间 |
| `qr_code` | `STRING` | 二维码 |
| `sort_no` | `BIGINT` | 排序号,优先级越小越高 |
| `remark` | `STRING` | 备注 |
| `relate_id` | `STRING` | 关联ID |
| `dr` | `STRING` | 是否删除 |
| `ts` | `BIGINT` | 时间戳 |
| `weight` | `DECIMAL(38,18)` | 装盘斤两 |
| `is_gift` | `STRING` | 是否赠品 |
| `is_discount` | `STRING` | 是否折扣 |
| `sale_manner` | `STRING` | 销售方式 |
| `combo_for_psnnum` | `BIGINT` | 套餐适合人数 |
| `dish_out_type_id` | `STRING` | 菜品对外分类ID |
| `fresh_time` | `BIGINT` |  |
| `is_cook` | `STRING` |  |
| `is_time_food` | `STRING` |  |
| `is_contain_pot` | `STRING` |  |
| `image_path_plane` | `STRING` |  |
| `i18n` | `STRING` |  |
| `display` | `STRING` | 是否展示估清菜品 |
| `dish_another_name` | `STRING` | 套餐别名 |
| `is_scan_order_show` | `STRING` | 扫码点餐是否显示 |
| `is_show_top` | `STRING` |  |
| `print_sort_no` | `STRING` |  |
| `is_market_show` | `STRING` |  |
| `start_num` | `BIGINT` | 起点份数 |
| `is_dine` | `STRING` | 堂食 |
| `is_takeout` | `STRING` | 外带 |
| `is_takeaway` | `STRING` | 外卖 |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `country` | `STRING` | 国家 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
