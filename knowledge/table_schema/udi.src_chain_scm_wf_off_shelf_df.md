# udi.src_chain_scm_wf_off_shelf_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_off_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主建 |
| `process_code` | `STRING` | 流程编码，xj+6位自增数据 |
| `process_name` | `STRING` | 流程名称 |
| `applicant_code` | `STRING` | 申请人工号 |
| `applicant_name` | `STRING` | 申请人名称 |
| `applicant_job_code` | `STRING` | 申请人岗位编码 |
| `applicant_job_name` | `STRING` | 申请人岗位名称 |
| `applicant_dept_code` | `STRING` | 申请人部门编码 |
| `applicant_dept_name` | `STRING` | 申请人部门名称 |
| `applicant_mobile` | `STRING` | 申请人联系方式 |
| `applicant_email` | `STRING` | 申请人邮箱 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_img_url` | `STRING` | 菜品图片URL |
| `off_shelf_time` | `BIGINT` | 下架时间 |
| `off_shelf_reason` | `STRING` | 下架原因 |
| `off_shelf_type` | `BIGINT` | 下架类型：1门店下架，2区域下架 |
| `process_status` | `BIGINT` | 流程状态：1未提交，2待审核，3审核中，4审核通过，-1审核不通过 |
| `create_time` | `BIGINT` | 创建时间 |
| `process_instance_id` | `STRING` | 流程实例ID |
| `nation_type` | `BIGINT` | 1国内，999国外 |
| `class_code` | `STRING` | 菜品二级品类编码 |
| `dr` | `STRING` | Y已删除，N未删除 |
| `refuse_reason` | `STRING` | 拒绝原因 |
| `nation_code` | `STRING` | 国家编码 |
| `nation_name` | `STRING` | 国家名称 |
| `submit_time` | `BIGINT` | 提交时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
