# udi.src_aidish_pro_bom_area_df

## 来源任务
- `knowledge/code/ads_open_dish_off_df.sql`
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_jxc_inventory_sales_warning_v2_df.sql`
- `knowledge/code/dwd_jxc_scm_material_unit_base_df.sql`
- `knowledge/code/dwd_strategy_inputdata_normal_remake_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `bom_relate_id` | `STRING` | bom主表关系id |
| `dish_code` | `STRING` | 菜品编码 |
| `relate_id` | `STRING` | 关系id |
| `area_name` | `STRING` | 区域名称 |
| `area_code` | `STRING` | 区域编码 |
| `area_type` | `BIGINT` | 菜品类型 1 全国 2 城市 |
| `updated_name` | `STRING` | 更新人 |
| `updated_time` | `DATETIME` | 更新时间 |
| `updated_code` | `STRING` | 更新人编码 |
| `dr` | `STRING` | 是否删除 |
| `change_status` | `STRING` | 1 正式数据   非1 快照数据 |
| `nation_code` | `STRING` | 地区标识 |
| `channel_code` | `STRING` | 国内海外标识 |
| `bom_type` | `INT` | BOM类型 |
| `bom_sort` | `INT` | BOM优先级 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
