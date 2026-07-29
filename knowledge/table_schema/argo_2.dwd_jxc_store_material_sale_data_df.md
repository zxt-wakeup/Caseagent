# argo_2.dwd_jxc_store_material_sale_data_df

## 来源任务
- `knowledge/code/dwd_jxc_store_material_sale_data_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_sale` | `STRING` | 物料销售情况(物料7日均销、14日均销json) |
| `new_material_flag` | `STRING` | 新品标识 |
| `new_material_json` | `STRING` | 新品昨日销量 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
