# udi.src_chain_scm_wf_dish_report_df_remainder

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `code` | `STRING` | 提报编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `source` | `BIGINT` | 提报来源 2:选品上架 3:招标上架 4:新品储备 5:新品上架 6:储备上架 |
| `purpose` | `BIGINT` | 提报目的 1:储备 2:上架 |
| `process_key` | `BIGINT` | 流程实例ID |
| `process_type` | `STRING` | 流程类型 |
| `create_user_code` | `STRING` | 申请人编码 |
| `create_user_name` | `STRING` | 申请人名称 |
| `depart_code` | `STRING` | 申请人部门编码 |
| `depart_name` | `STRING` | 申请人部门名称 |
| `job_code` | `STRING` | 申请人岗位编码 |
| `job_name` | `STRING` | 申请人岗位名称 |
| `submit_time` | `DATETIME` | 提交日期 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 更新时间 |
| `dr` | `BIGINT` | 逻辑删除标记，0:正常，1:已删除 |
| `status` | `BIGINT` | 状态 {0:未提交 1:待审核 2:审核中 3:审核不通过 6:审核通过 7:归档} |
| `need_taste` | `BIGINT` | 是否需要品鉴 0：不需要 1：需要 |
| `taste_status` | `BIGINT` | 品鉴状态 0：品鉴不通过 1：品鉴通过 |
| `product_id` | `BIGINT` | 产品基本信息ID |
| `menu_id` | `BIGINT` | 菜单ID |
| `shelve_id` | `BIGINT` | 上架信息ID |
| `finance_id` | `BIGINT` | 财务信息ID |
| `price_id` | `BIGINT` | 财务定价ID |
| `risk_id` | `BIGINT` | 风险评估ID |
| `factory_id` | `BIGINT` | 食安审厂ID |
| `hk_code` | `STRING` | 黄卡编码 |
| `other_id` | `BIGINT` | 其他信息ID |
| `translation_id` | `BIGINT` | 翻译ID |
| `bom_relate_id` | `STRING` |  |
| `version` | `STRING` | 版本 |
| `tax_rate_status` | `STRING` | 海外门店税率配置状态 |
| `taste_file_url` | `STRING` | 品鉴上传的文件地址 |
| `taste_file_name` | `STRING` | 品鉴上传的文件名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
