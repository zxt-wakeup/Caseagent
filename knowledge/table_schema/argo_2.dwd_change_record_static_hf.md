# argo_2.dwd_change_record_static_hf

## 来源任务
- `knowledge/code/dwd_algo_fruit_vegetable_new_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_change_record_static_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `shop_id` | `STRING` | 店铺ID |
| `material_code` | `STRING` | 物料编码 |
| `material_base_unit_code` | `STRING` | 物料基本单位编码 |
| `t_7_arrive` | `DOUBLE` | t-7天到达量(同比) |
| `t_1_arrive` | `DOUBLE` | 1天到达量 |
| `t_1_out` | `DOUBLE` | 1天出库量 |
| `t_arrive` | `DOUBLE` | 到达量 |
| `t_out` | `DOUBLE` | 出库量 |
| `replace_yesterday_out` | `DOUBLE` |  |
| `replace_max30_in` | `DOUBLE` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
