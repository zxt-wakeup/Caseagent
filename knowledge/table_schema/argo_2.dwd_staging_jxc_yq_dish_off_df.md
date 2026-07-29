# argo_2.dwd_staging_jxc_yq_dish_off_df

## 来源任务
- `knowledge/code/dwd_jxc_dish_off_df.sql`
- `knowledge/code/dwd_staging_jxc_yq_dish_off_df.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | ID |
| `eff_time` | `STRING` | 生效时间 |
| `create_time` | `STRING` | 创建时间 |
| `create_by` | `STRING` | 创建人ID |
| `create_name` | `STRING` | 创建人姓名 |
| `update_time` | `STRING` | 更新时间 |
| `update_by` | `STRING` | 更新人ID |
| `update_name` | `STRING` | 更新人姓名 |
| `job_code` | `STRING` | 岗位编码 |
| `job_name` | `STRING` | 岗位名称 |
| `department_code` | `STRING` | 部门编码 |
| `department_name` | `STRING` | 部门名称 |
| `group_code` | `STRING` | 集团编码 |
| `brand_code` | `STRING` | 品牌编码 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `status` | `STRING` | 0: 草稿 \| 1: 待审核 \| 2: 审核中 \| 3: 审核通过 \| 4: 审核不通过 |
| `process_type` | `STRING` | 数据类型 2为产品上架 |
| `off_reason` | `STRING` | 下架原因 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `section_value` | `STRING` | 原始数据 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
