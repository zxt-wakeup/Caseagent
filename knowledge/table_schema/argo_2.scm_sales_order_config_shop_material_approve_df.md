# argo_2.scm_sales_order_config_shop_material_approve_df

## 来源任务
- `knowledge/code/ads_algo_open_store_type_df.sql`
- `knowledge/code/scm_sales_order_config_shop_material_approve_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键ID |
| `shop_id` | `STRING` | 门店ID |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `parent_category_id` | `STRING` | 一级分类ID |
| `parent_category_name` | `STRING` | 一级分类名称 |
| `operate_code` | `STRING` | 申请人code |
| `operate_name` | `STRING` | 申请人名称 |
| `operate_time` | `TIMESTAMP` | 申请时间 |
| `operate_remark` | `STRING` | 申请备注 |
| `operate_status` | `BIGINT` | 申请类型 1：加入智能，2：取消智能 |
| `approve_code` | `STRING` | 审批人code |
| `approve_name` | `STRING` | 审批人名称 |
| `approve_remark` | `STRING` | 审批备注 |
| `approve_time` | `TIMESTAMP` | 审批时间 |
| `approve_status` | `BIGINT` | 审批状态 0：审批中，1：通过，2：拒绝 |
| `operate_reason` | `STRING` | 申请原因 |
| `shop_name` | `STRING` | 门店名称 |
| `fei_shu_approval_code` | `STRING` | 审批实例code |
| `fei_shu_instance_code` | `STRING` | 审批实例 审批单 code |
| `replace_status` | `BIGINT` | 替代物料集状态，0：否，1：完全替代 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `group_name` | `STRING` | 物料集名称 |
| `replace_all` | `STRING` | 是否审批全部替换物料 |
| `dish_info_snapshot` | `STRING` | 菜品快照信息 |
| `replace_material_snapshot` | `STRING` | 替换物料集快照信息 |
| `bom_snapshot` | `STRING` | bom快照信息 |
| `task_id` | `STRING` | 审批任务id |
| `last_open_time_snapshot` | `STRING` | 最近开货日快照信息 |
| `label_snapshot` | `STRING` | 物料标签快照 |
| `operate_bom_snapshot` | `STRING` | 申请bom快照信息 |
| `approve_user_json` | `STRING` | 多人审批Map 工号：飞书userId |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
