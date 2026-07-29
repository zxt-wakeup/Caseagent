# argo_2.src_scm_config_field_value_group_hf

## 来源任务
- `knowledge/code/dwd_algo_dish_forecast_refine_di.sql`
- `knowledge/code/dwd_algo_material_recommend_check_deal_rule_df.sql`
- `knowledge/code/dwd_jxc_consumables_strategy_deal_df.sql`
- `knowledge/code/dwd_jxc_cutoff_material_deal_df.sql`
- `knowledge/code/dwd_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_strategy_inputdata_yy_sealstock_remake_hf.sql`
- `knowledge/code/dws_algo_material_recommend_cutoff_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/src_scm_config_field_value_group_hf.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `INT` | 主键Id |
| `module_type_id` | `INT` | 模块下自增id |
| `module_type` | `STRING` | 模块类型，标识适用的功能模块 |
| `config_values_json` | `STRING` | 配置值的json形式,中台使用 |
| `effect_time` | `TIMESTAMP` | 生效时间 |
| `failure_time` | `TIMESTAMP` | 失效时间 |
| `status` | `INT` | 数据状态（0-有效，1-失效） |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `config_id` | `INT` | 配置类型表ID |
| `priority` | `INT` | 优先级 |
| `config_view_json` | `STRING` | 前端json |
| `create_name` | `STRING` | 创建人 |
| `update_name` | `STRING` | 更新人 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
