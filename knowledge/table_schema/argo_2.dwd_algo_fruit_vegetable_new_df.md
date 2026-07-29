# argo_2.dwd_algo_fruit_vegetable_new_df

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `ord_way` | `STRING` | 计算方法 |
| `order_type` | `STRING` | 品类 |
| `spec_order_unit` | `STRING` | 大小单位 |
| `target_inventory` | `DOUBLE` | 目标库存 |
| `ro_opendate_inventory_num` | `DOUBLE` | 理论库存 |
| `available_stock` | `DOUBLE` | 目标库存 |
| `use_stock` | `DOUBLE` | 使用参与计算的库存 |
| `inv_countdiff` | `DOUBLE` | 盘点日距今天数 |
| `theory_num` | `DOUBLE` | 销售日节假日系数*参考销量or参考订货量 |
| `cru_base_recommend` | `DOUBLE` | 实际推荐量（目标-期初计算的） |
| `base_recommend` | `DOUBLE` | 如果推荐量>（销售日节假日系数*参考销量or参考订货量），则修正为销售日节假日系数*参考销量or参考订货量 |
| `base_recommend1` | `DOUBLE` | 考虑历史开货量的基本推荐量 |
| `base_recommend_count` | `DOUBLE` | 历史推荐次数 |
| `his_recommend` | `DOUBLE` | 历史开货量 |
| `his_recommend_count` | `DOUBLE` | 历史开货次数 |
| `pos_store_id` | `STRING` | pos门店id |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
