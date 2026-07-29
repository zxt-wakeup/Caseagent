# argo_2.dwd_chain_scm_material_calc_df

## 来源任务
- `knowledge/code/ads_small_scm_should_inventory_bi_di.sql`
- `knowledge/code/dwd_small_start_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `last_inv_time` | `STRING` | 最近一次盘点时间 |
| `material_code` | `STRING` | 物料编码 |
| `busi_date` | `STRING` | 截至 bizdate 取到的最后业务日期 |
| `in_qty` | `STRING` | 最后有效业务日期当天入库量 |
| `consume_qty` | `STRING` | 最后有效业务日期当天理论消耗量 |
| `onthewaynum` | `STRING` | 最近7天在途量 |
| `theory_stock_without_ontheway` | `STRING` | 不含在途量的理论库存 |
| `theory_stock` | `STRING` | 含在途量的最终理论库存 |
| `ztqs_inv` | `STRING` | 应签未签在8~11点之间签收的物料量 |
| `theory_stock_2` | `STRING` | 含应签未签在8~11点之间签收的物料量的最终理论库存 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
