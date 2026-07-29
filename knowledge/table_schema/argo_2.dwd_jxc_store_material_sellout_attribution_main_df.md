# argo_2.dwd_jxc_store_material_sellout_attribution_main_df

## 来源任务
- `knowledge/code/de_qbi_store_material_sellout_attribution_main_df.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_main_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `adb_time` | `STRING` | 归因日期 |
| `store_code` | `STRING` | 门店编码 |
| `pos_store_id` | `STRING` | POS门店ID |
| `customer_code` | `STRING` | 客户编码 |
| `store_name` | `STRING` | 门店名称 |
| `area` | `STRING` | 大区 |
| `prov_name` | `STRING` | 省份名称 |
| `city_name` | `STRING` | 城市名称 |
| `buss_status_descr` | `STRING` | 门店营业状态 |
| `mid_store_flag` | `BIGINT` | 中台门店标识 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_type_name1` | `STRING` | 菜品一级类型 |
| `dish_type_name2` | `STRING` | 菜品二级类型 |
| `create_time` | `STRING` | 沽清创建时间 |
| `cancle_time` | `STRING` | 沽清取消时间 |
| `task_start_dt` | `STRING` | 任务开始日期 |
| `dish_on_status` | `STRING` | 菜品上架状态 |
| `dish_off_status` | `STRING` | 菜品下架状态 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_group_id` | `STRING` | 替换物料组ID |
| `material_group_id_adj` | `STRING` | 归因聚合物料组ID，无替换组时取物料编码 |
| `parent_category_name` | `STRING` | 物料父类目名称 |
| `category_name` | `STRING` | 物料类目名称 |
| `storage_mode_label` | `STRING` | 存储方式标签 |
| `is_sa` | `STRING` | 是否SA |
| `open_goods` | `BIGINT` | 门店物料开货配置标识 |
| `order_date` | `STRING` | 订货日期 |
| `recommend_date` | `STRING` | 推荐日期 |
| `est_receive_dt` | `STRING` | 预计到货日期 |
| `start_dt` | `STRING` | BP销量统计开始日 |
| `end_dt` | `STRING` | BP销量统计结束日 |
| `day_diff` | `STRING` | BP销量统计周期 |
| `leading_time` | `BIGINT` | 到货周期 |
| `forecast_after_tomorrow` | `DOUBLE` | 后日预测 |
| `bp_forecast` | `DOUBLE` | BP窗口预测销量 |
| `replace_recommendnum` | `DOUBLE` | 替换物料组推荐开货量合计 |
| `org_order_qty` | `DOUBLE` | 原始下单量-基础单位 |
| `real_order_qty` | `DOUBLE` | 实际发货量-基础单位 |
| `received_qty_until_bizdate` | `DOUBLE` | 截至业务日签收量-基础单位 |
| `accept` | `BIGINT` | 是否采纳推荐量 |
| `replace_recommend_cnt` | `BIGINT` | 替换物料组推荐物料数 |
| `begin_available_stock_group` | `DOUBLE` | 物料组期初库存 |
| `sales_amount_group` | `DOUBLE` | 物料组单日实际销量 |
| `bp_sales_group` | `DOUBLE` | 物料组BP窗口实际销量 |
| `sellout_group` | `BIGINT` | 物料组是否缺货 |
| `begin_available_stock` | `DOUBLE` | 期初库存 |
| `sales_amount` | `DOUBLE` | 单日实际销量 |
| `bp_sales` | `DOUBLE` | BP窗口实际销量 |
| `bp_sales_save` | `DOUBLE` | 历史存表BP窗口实际销量 |
| `sellout` | `BIGINT` | 物料是否缺货 |
| `target_inventory` | `DOUBLE` | 目标库存 |
| `calc_beginning_inventory` | `DOUBLE` | 算法预测期初库存 |
| `recommendnum` | `DOUBLE` | 算法推荐开货量 |
| `recommendnum_base_unit` | `DOUBLE` | 推荐开货量-基础单位 |
| `spec_num` | `DOUBLE` | 规格数量-基础单位 |
| `adjust_num` | `DOUBLE` | 修正订货数-基础单位 |
| `hood_sign` | `STRING` | 兜底标识 |
| `reason_level_1` | `STRING` | 菜品沽清一级原因 |
| `reason_level_2` | `STRING` | 菜品沽清二级原因 |
| `reason` | `STRING` | 一级缺货归因 |
| `sub_reason` | `STRING` | 二级缺货归因 |
| `order_issue_flag` | `BIGINT` | 是否进入物料缺货归因 |
| `case_cnt` | `BIGINT` | 归因样本总数 |
| `ds` | `STRING` | 业务日期yyyymmdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 业务日期yyyymmdd |
