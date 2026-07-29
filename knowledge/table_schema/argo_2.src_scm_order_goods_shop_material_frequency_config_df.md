# argo_2.src_scm_order_goods_shop_material_frequency_config_df

## 来源任务
- `knowledge/code/ads_algo_yy_config_category_details_df.sql`
- `knowledge/code/dwd_jxc_scm_store_material_order_freq_hf.sql`
- `knowledge/code/src_scm_order_goods_shop_material_frequency_config_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | 门店id |
| `shop_name` | `STRING` | 门店名称 |
| `warehouse_name` | `STRING` | 大仓名称 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `date_time` | `DATETIME` | 影响日期 |
| `open_flag` | `BIGINT` | 1:开货,0:不开货 |
| `status` | `BIGINT` | 1:有效,0:无效 |
| `whether_calculation` | `BIGINT` | 1:参与，0:不参与 |
| `create_user_name` | `STRING` | 创建人名称 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `update_user_name` | `STRING` | 更新人名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
