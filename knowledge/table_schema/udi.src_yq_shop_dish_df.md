# udi.src_yq_shop_dish_df

## 来源任务
- `knowledge/code/ads_yc_store_dish_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | id |
| `group_code` | `STRING` | 集团编码 |
| `brand_code` | `STRING` | 品牌编码 |
| `shop_code` | `STRING` | 门店编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `area` | `BIGINT` | 产品归属 0:总部 1:大区 |
| `category_code` | `STRING` | 所属分类 |
| `dish_type` | `BIGINT` | 菜品类型 1普通菜品，2锅底 4套餐 |
| `eff_status` | `BIGINT` | 上架状态： 0 下架，1 上架 |
| `eff_time` | `DATETIME` | 生效时间 |
| `date_sensitive` | `BIGINT` | 限制时间售卖 0 不限制 1 限制 |
| `time_sensitive` | `BIGINT` | 限制时段售卖 0 不限制 1 限制 |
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
