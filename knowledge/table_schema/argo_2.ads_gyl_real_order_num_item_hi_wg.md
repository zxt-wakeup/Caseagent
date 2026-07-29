# argo_2.ads_gyl_real_order_num_item_hi_wg

## 来源任务
- `knowledge/code/ads_gyl_real_order_num_item_hi_wg.sql`
- `knowledge/code/dwd_chain_scm_material_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `customer_code` | `STRING` | 蜀海门店编码 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | POS门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `delivery_date` | `STRING` | 到货时间 |
| `create_time` | `STRING` | 创建时间 |
| `last_modifier_time` | `STRING` | 更新时间 |
| `open_num` | `DOUBLE` | 开货数量 |
| `unit_no` | `STRING` | 开货单位编码 |
| `unit_name` | `STRING` | 开货单位名称 |
| `material_base_unit_name` | `STRING` | 基本单位单位名称 |
| `material_base_unit_code` | `STRING` | 基本单位单位编码 |
| `real_order` | `DOUBLE` | 基本单位订货数 |
| `product_name` | `STRING` | 产品名称 |
| `open_bill_id` | `STRING` | 采购单编号 |
| `consignment_order_id` | `STRING` | 交货单id |
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
| `hh` | `STRING` |  |
