# udi.ods_chain_scm_receive_bill_detail_used_inventory_hf

## 来源任务
- `knowledge/code/ads_gyl_real_order_num_item_hi_wg.sql`
- `knowledge/code/dwd_argo_realtime_ontheway_hf.sql`
- `knowledge/code/dwd_gyl_real_order_id_hi.sql`
- `knowledge/code/dwd_gyl_real_order_owid_hi.sql`
- `knowledge/code/dwd_jxc_afternoon_trans_inventory_chg_hf.sql`
- `knowledge/code/dwd_jxc_store_material_sellout_attribution_preprocess_df.sql`
- `knowledge/code/dwd_stock_goods_ontheway_snapshot_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键id |
| `receive_bill_id` | `STRING` | 收货单号 |
| `open_bill_id` | `STRING` | 采购单编号 |
| `order_item_id` | `BIGINT` | 蜀海订单明细主键 |
| `open_bill_status` | `STRING` | 采购单状态 |
| `next_person` | `STRING` | 下单人 |
| `open_bill_date` | `DATETIME` | 下单时间 |
| `material_name` | `STRING` | 物料名称 |
| `product_name_simple` | `STRING` | 物料名称简拼 |
| `material_id` | `STRING` | 物料编号 |
| `specific_type` | `STRING` | 规格 |
| `specific_type_cpde` | `STRING` | 规格code |
| `unit_type` | `STRING` | 单位 |
| `unit_type_code` | `STRING` | 单位code |
| `order_num` | `DOUBLE` | 订货数量 |
| `deliver_num` | `DOUBLE` | 发货数量 |
| `submit_deliver_num` | `DOUBLE` | 提交的发货数量 |
| `deviation_limit` | `STRING` | 收货允差上限 |
| `receive_num` | `STRING` | 收货数量 |
| `manufacture_date` | `STRING` | 生产日期 |
| `batch_num` | `STRING` | 批次号 |
| `remark` | `STRING` | 备注 |
| `abnormal_cause` | `STRING` | 差异原因 |
| `abnormal_cause_image` | `STRING` | 差异图片地址 |
| `rough_weight` | `STRING` | 毛重 |
| `net_weight` | `STRING` | 去皮重量 |
| `sweetness` | `STRING` | 甜度 |
| `pesticide_residues` | `STRING` | 农残测试 |
| `receive_user` | `STRING` | 接收人 |
| `receive_time` | `DATETIME` | 接收时间 |
| `pic_path` | `STRING` | 照片留存，json格式 |
| `repeat_weight` | `DOUBLE` | 复秤重量 |
| `receiving_status` | `STRING` | 收货状态 0未签收，1已签收 |
| `sign_result` | `STRING` | 签收结果 |
| `is_del` | `STRING` | 是否删除，N存在，Y删除 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `quality_check_pic` | `STRING` | 质量抽检图片,list json格式 |
| `repeat_weight_pic` | `STRING` | 复称图片,list json格式 |
| `edit_status` | `TINYINT` | 0:可以编辑,1:不可以编辑 |
| `seal_no` | `STRING` | 封条号 |
| `order_type` | `STRING` | 订单类型枚举 常规订单：REGULAR_ORDER 补签:SUPPLEMENT_RETURN 大宗零库存:ZERO_STOCK 片区零库存:AREA_STOCK 直送:ZS |
| `sign_status` | `STRING` | 是否待签合同 |
| `contract_id` | `STRING` | 合同id |
| `consignment_order_id` | `STRING` | 交货单id |
| `consignment_order_item_status` | `STRING` | 交货单明细状态 |
| `consignment_order_status` | `STRING` | 交货单主表状态 |
| `sku_id` | `STRING` | 商品编码(传回蜀海) |
| `cooperate_business_name` | `STRING` | 合作业务主体名称 |
| `cooperate_business_id` | `STRING` | 合作业务主体编码 |
| `cooperate_business_type` | `STRING` | 合作业务主体类型;5代表海雁工厂 |
| `first_warn_time` | `DATETIME` | 首次报警时间 |
| `exist_deliver_num_status` | `TINYINT` | 是否有发货数量，1:是,0:否 |
| `synchronization_shu_hai_status` | `TINYINT` | 同步蜀海状态,0:未收货,1:未同步,2:已同步 |
| `warn_times` | `BIGINT` | 同步蜀海次数 |
| `quality_check_num` | `DOUBLE` | 质量抽检数量 |
| `quality_check_unqualified_num` | `DOUBLE` | 质量抽检不合格数量 |
| `manufacture_date_flag` | `STRING` | 生产日期是否一致  0:否 1:是 |
| `submit_manufacture_date` | `STRING` | 提交的生产日期 |
| `quality_check_flag` | `STRING` | 是否抽检,是:1,否:0 |
| `repeat_weight_flag` | `STRING` | 是否复称,是:1,否:0 |
| `sweetness_flag` | `STRING` | 是否检测甜度,是:1,否:0 |
| `mul_product_date` | `STRING` | 生产日期是否必检 1必检，0，非必检 |
| `line_no` | `INT` |  |
| `etl_date` | `STRING` | 插入时间 |
| `submit_receive_time` | `DATETIME` |  |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
