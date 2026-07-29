# udi.src_chain_scm_wf_price_shelf_shop_df_reminder

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `foreign_key` | `STRING` | 外键 |
| `standard_code` | `STRING` | 规格编码 |
| `standard` | `STRING` | 规格 |
| `current_price` | `STRING` | 当前价格 |
| `apply_price` | `STRING` | 申请价格 |
| `area_code` | `STRING` | 区域编码 |
| `area_name` | `STRING` | 区域名称 |
| `city_id` | `STRING` | 城市编码 |
| `city_name` | `STRING` | 城市名称 |
| `store_id` | `STRING` | 门店id |
| `store_name` | `STRING` | 门店名称 |
| `stand_store_id` | `STRING` | 门店编码 |
| `dr` | `STRING` | 删除标识 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
