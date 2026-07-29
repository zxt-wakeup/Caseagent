# udi.src_chain_scm_wf_dish_extension_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `task_name` | `STRING` | 任务名称 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品code |
| `class1_name` | `STRING` | 大类 |
| `class1_code` | `STRING` | 大类code |
| `class2_name` | `STRING` | 品类 |
| `class2_code` | `STRING` | 品类code |
| `class3_name` | `STRING` | 细分类 |
| `class3_code` | `STRING` | 细分类code |
| `description` | `STRING` | 详细说明 现改为菜品特点  锅底特点 |
| `introduction` | `STRING` | 菜品简介   现改为涮煮时间 |
| `image_path_big` | `STRING` | 菜品图片大 |
| `image_path_middle` | `STRING` | 菜品图片中 |
| `image_path_small` | `STRING` | 菜品图片小 |
| `i18n` | `STRING` | 菜品翻译信息 |
| `reporting_time` | `DATETIME` | 提交时间 |
| `is_china` | `STRING` | 0:国内；1:国外 |
| `submit_name` | `STRING` | 提交人 |
| `submit_code` | `STRING` | 提交人oa账号 |
| `submit_dept` | `STRING` | 提交人部门 |
| `submit_position` | `STRING` | 提交人职位 |
| `purchaser_name` | `STRING` | 采购人 |
| `purchaser_code` | `STRING` | 采购人code |
| `approval_status` | `BIGINT` | 0：未发起；1：未提交；2：待审核；<br>3：审核中；4：审核通过；5：审核不通过； |
| `process_key` | `BIGINT` | 审批id |
| `hk_code` | `STRING` | 黄卡code |
| `finance_rate_id` | `BIGINT` | 财务表主键 |
| `finance_price_id` | `BIGINT` | 定价表主键 |
| `approve_factory` | `BIGINT` | 审厂信息主键 |
| `rick_common` | `BIGINT` | 风险评估信息主键 |
| `shelve_id` | `BIGINT` | 上架表主键 |
| `moudle_edit_json` | `STRING` | 模块是否修改的json结构体 |
| `todo_type` | `BIGINT` | 0门店推广；1区域推广 |
| `is_delete` | `STRING` | 是否删除；0：否1：是 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `nation_name` | `STRING` |  |
| `nation_code` | `STRING` |  |
| `code` | `STRING` | 唯一编码 |
| `tax_rate_status` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
