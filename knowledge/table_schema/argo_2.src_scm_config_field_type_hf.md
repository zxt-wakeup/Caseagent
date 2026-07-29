# argo_2.src_scm_config_field_type_hf

## 来源任务
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_cutoff_material_deal_df.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_sealstock_remake_hf.sql`
- `knowledge/code/dws_algo_material_recommend_cutoff_df.sql`
- `knowledge/code/src_scm_config_field_type_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `INT` | 主键Id |
| `config_name` | `STRING` | 配置项名称 |
| `config_code` | `STRING` | 配置项code |
| `is_delete` | `INT` | 是否删除（0-正常，1-删除） |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
