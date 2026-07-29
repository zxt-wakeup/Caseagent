# udi.ods_ipms_pro_pot_dish_df

## 来源任务
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `company_id` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `pot_type_relate_id` | `STRING` | 锅型关联ID |
| `dish_relate_id` | `STRING` | 底料关联ID（菜品关联ID） |
| `show_name` | `STRING` | 显示名称 |
| `price` | `DECIMAL(38,18)` | 价格 |
| `combo_highest_price` | `DECIMAL(38,18)` |  |
| `single_highest_price` | `DECIMAL(38,18)` |  |
| `enable_bi` | `STRING` | 启用状态 |
| `disable_time` | `BIGINT` |  |
| `create_time` | `BIGINT` | 创建时间 |
| `creator_id` | `STRING` | 创建人ID |
| `modify_time` | `BIGINT` | 修改时间 |
| `modifier_id` | `STRING` | 修改人ID |
| `dr` | `STRING` | 是否删除 |
| `ts` | `BIGINT` | 时间戳 |
| `inner_code` | `STRING` | 内部编码（天子星） |
| `dish_standard_relate_id` | `STRING` | [A]菜品规格关联ID，取菜品规格关联表中的关联ID |
| `i18n` | `STRING` |  |
| `etl_flag` | `STRING` | 增删标识 |
| `etl_date` | `STRING` | 业务数据变动时间 |
| `etl_time` | `STRING` | 增量数据批量写入时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
