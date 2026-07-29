# alg_prd.ads_jxc_scm_shop_material_purchase_sales_df

## 来源任务
- `knowledge/code/ads_jxc_scm_shop_material_purchase_sales_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 门店id |
| `data_time` | `DATETIME` | 统计日期 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `purchase_num` | `DOUBLE` | 进数量 |
| `sales_num` | `DOUBLE` | 销数量 |
| `etl_time` | `DATETIME` | 创建时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
