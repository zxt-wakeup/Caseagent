# argo_2.dwd_jxc_sale_stock_change_base_hf

## 来源任务
- `knowledge/code/dwd_jxc_sale_stock_change_base_hf.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `receive` | `STRING` | 接收 |
| `sell` | `STRING` | 销售 |
| `recommend_list` | `STRING` | 过去四天实际下单数 |
| `sale_out_list` | `STRING` | 过去四天销售出库 |
| `inventory` | `STRING` | 实时库存,包含可替换物料集 |
| `trans_inventory` | `STRING` | 在途库存信息json,包含可替换物料集 |
| `out_sale` | `STRING` | 出库销售 |
| `residue` | `STRING` | 剩余库存 |
| `material_unit` | `STRING` | 库存单位 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
