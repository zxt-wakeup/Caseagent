# alg_prd.ads_algo_material_claim_di

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店ID（主键） |
| `store_code` | `STRING` | 门店code（主键） |
| `store_name` | `STRING` | 店铺名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_unit_code` | `STRING` | 基本单位 |
| `claim_num` | `STRING` | 领用数量 |
| `sale_quantity` | `STRING` | 出库数量 |
| `claim_ratio` | `STRING` | 领用占比 |
| `loss_ratio` | `STRING` | 其他损耗占比 |
| `claim_loss_ratio` | `STRING` | 领用+损耗占比 |
| `ms` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` |  |
| `ds` | `STRING` |  |
