# argo_2.src_scm_check_tools_config_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_deal_rule_df.sql`
- `knowledge/code/src_scm_check_tools_config_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `config_group_id` | `BIGINT` | 配置表id |
| `config_name` | `STRING` | 规则名称 |
| `config_type` | `STRING` | 规则类型 |
| `config_desc` | `STRING` | 规则描述 |
| `config_level` | `BIGINT` | 规则等级,1/2/3 |
| `parent_category_list` | `STRING` | 一级分类汇总(中台推送) |
| `category_list` | `STRING` | 二级分类汇总(中台推送) |
| `shop_id_list` | `STRING` | 门店id汇总(中台推送) |
| `material_code_list` | `STRING` | 物料编码汇总(中台推送) |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `create_name` | `STRING` | 创建人 |
| `update_name` | `STRING` | 更新人 |
| `dr` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
