# alg_prd.ods_algo_dish_new_is_regard_di

## 来源任务
- `knowledge/code/dwd_dish_new_final_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `source_type` | `STRING` | 上架类型 |
| `status_type` | `STRING` | 审批流程 |
| `submit_time` | `STRING` | 提报时间 |
| `create_time` | `STRING` | 创建时间 |
| `create_user_name` | `STRING` | 申请人 |
| `dish_type` | `STRING` | 提报类型 |
| `is_regard` | `STRING` | 是否需要预测关注 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
