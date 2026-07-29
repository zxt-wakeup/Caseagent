# udi.ods_pcm_pro_dish_standard_di

## 来源任务
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | [A]主键 |
| `company_id` | `STRING` | [A]商户ID |
| `shop_id` | `STRING` | [A]门店ID |
| `relate_id` | `STRING` | [A]关联ID |
| `dish_relate_id` | `STRING` |  |
| `standard_relate_id` | `STRING` | [A]规格关联ID |
| `show_name` | `STRING` | [A]菜品显示名称 |
| `dish_unicode` | `STRING` | [A]菜品唯一编码(用于天子星对接) |
| `count_state` | `STRING` | 数量说明 |
| `dish_price` | `DECIMAL(38,18)` |  |
| `member_price` | `DECIMAL(38,18)` |  |
| `ref_cost_price` | `DECIMAL(38,18)` |  |
| `is_default` | `STRING` | [A]是否默认 |
| `sort_no` | `BIGINT` | [A]序号 |
| `enable_bi` | `STRING` | 启用状态 |
| `disable_time` | `BIGINT` | 停用时间 |
| `ts` | `BIGINT` | 时间戳 |
| `dr` | `STRING` | 删除标志 |
| `i18n` | `STRING` |  |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
