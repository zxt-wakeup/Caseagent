# argo_2.dwd_jxc_ultra_short_shelf_life_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_jxc_ultra_short_shelf_life_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `material_code` | `STRING` | 物料编码 |
| `t_minus1_expired_num` | `DOUBLE` | T-1过期量 |
| `t_expired_base_unit_num` | `DOUBLE` | T日过期量(基础单位) |
| `t1_expired_base_unit_num` | `DOUBLE` | T+1过期量(基础单位) |
| `t2_expired_base_unit_num` | `DOUBLE` | T+2过期量(基础单位) |
| `t3_expired_base_unit_num` | `DOUBLE` | T+3过期量(基础单位) |
| `t4_expired_base_unit_num` | `DOUBLE` | T+4过期量(基础单位) |
| `t5_expired_base_unit_num` | `DOUBLE` | T+5过期量(基础单位) |
| `t6_expired_base_unit_num` | `DOUBLE` | T+6过期量(基础单位) |
| `t7_expired_base_unit_num` | `DOUBLE` | T+7过期量(基础单位) |
| `is_over_short_shelf_life` | `STRING` | 是否超过短保阈值 |
| `d_yesterday_expired_base_unit_num` | `DOUBLE` | 单物料T-1过期量 |
| `d_t_expired_base_unit_num` | `DOUBLE` | 单物料T日过期量(基础单位) |
| `d_t1_expired_base_unit_num` | `DOUBLE` | 单物料T+1过期量(基础单位) |
| `d_t2_expired_base_unit_num` | `DOUBLE` | 单物料T+2日过期量(基础单位) |
| `d_t3_expired_base_unit_num` | `DOUBLE` | 单物料T+3日过期量(基础单位) |
| `d_t4_expired_base_unit_num` | `DOUBLE` | 单物料T+4日过期量(基础单位) |
| `d_t5_expired_base_unit_num` | `DOUBLE` | 单物料T+5日过期量(基础单位) |
| `d_t6_expired_base_unit_num` | `DOUBLE` | 单物料T+6日过期量(基础单位) |
| `d_t7_expired_base_unit_num` | `DOUBLE` | 单物料T+7日过期量(基础单位) |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
