# udi.src_chain_scm_wf_off_shelf_shop_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_off_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主建 |
| `off_shelf_id` | `STRING` | 下架申请ID |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `off_shelf_time` | `BIGINT` | 下架时间 |
| `update_time` | `BIGINT` | 更新时间 |
| `update_code` | `STRING` | 更新人编码 |
| `update_name` | `STRING` | 更新人名称 |
| `store_manager_code` | `STRING` | 门店经理编码 |
| `store_manager_name` | `STRING` | 店经理名称 |
| `off_shelf_status` | `STRING` | Y已下架，N未下架 |
| `dr` | `STRING` | Y已删除 N未删除 |
| `process_status` | `BIGINT` | 流程状态，与下架申请主表一致 |
| `new_column` | `BIGINT` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
