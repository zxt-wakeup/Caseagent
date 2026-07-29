# alg_prd.src_scm_white_list_common_configuration_shop_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_on_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `config_id` | `BIGINT` |  |
| `shop_id` | `STRING` |  |
| `dr` | `STRING` |  |
| `creator_code` | `STRING` |  |
| `creator_name` | `STRING` |  |
| `modifier_code` | `STRING` |  |
| `modifier_name` | `STRING` |  |
| `create_time` | `DATETIME` |  |
| `modify_time` | `DATETIME` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
