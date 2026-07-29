# udi.src_chain_scm_wf_dish_shelf_shop_df_reminder

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品code |
| `class1_name` | `STRING` | 大类 |
| `class1_code` | `STRING` | 大类code |
| `class2_name` | `STRING` | 品类 |
| `class2_code` | `STRING` | 品类code |
| `class3_name` | `STRING` | 细分类 |
| `class3_code` | `STRING` | 细分类code |
| `reporting_time` | `DATETIME` | 提交时间 |
| `is_china` | `STRING` | 0:国内；1:国外 |
| `submit_name` | `STRING` | 提交人 |
| `submit_position` | `STRING` | 提交人职位 |
| `submit_code` | `STRING` | 提交人oa账号 |
| `submit_dept` | `STRING` | 提交人部门 |
| `approval_status` | `BIGINT` | 0：未提交；1：待审核；<br>2：审核中；6：审核通过；3：审核不通过； |
| `process_key` | `BIGINT` | 审批id |
| `moudle_edit_json` | `STRING` | 模块是否修改的json结构体 |
| `dr` | `STRING` | 是否删除；0：否1：是 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 更新人 |
| `shelf_time` | `DATETIME` | 上架时间 |
| `now` | `STRING` | 0立即生效 |
| `nation_code` | `STRING` | 国家编码 |
| `nation_name` | `STRING` | 国家名称 |
| `code` | `STRING` | 门店上架编码 |
| `tax_rate_status` | `STRING` |  |
| `tax_send_status` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
