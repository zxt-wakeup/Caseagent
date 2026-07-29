# udi.src_yq_shop_dish_relate_df

## 来源任务
- `knowledge/code/ads_yc_store_dish_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | id |
| `group_code` | `STRING` | 集团编码 |
| `brand_code` | `STRING` | 品牌code |
| `shop_code` | `STRING` | 门店code |
| `dish_code` | `STRING` | 菜品编码 |
| `relate_type` | `BIGINT` | 关联数据类型 1.菜品规格，2.菜品业务线 |
| `relate_code` | `STRING` | 关联数据code |
| `status` | `BIGINT` | 启用状态，1启用，0禁用 |
| `attr_value` | `STRING` | 关联数据数据 |
| `state` | `BIGINT` | 逻辑删除状态，1正常，0逻辑删除 |
| `attributes` | `STRING` | 扩展信息 |
| `remark` | `STRING` | 备注 |
| `version` | `BIGINT` | 数据版本号 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_by` | `STRING` | 创建人 |
| `create_name` | `STRING` | 创建人名称 |
| `update_time` | `DATETIME` | 修改时间 |
| `update_by` | `STRING` | 修改人 |
| `update_name` | `STRING` | 修改人名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
