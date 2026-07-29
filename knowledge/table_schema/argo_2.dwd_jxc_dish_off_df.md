# argo_2.dwd_jxc_dish_off_df

## 来源任务
- `knowledge/code/dwd_jxc_dish_off_df.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `process_status_name` | `STRING` | 流程状态：1未提交，2待审核，3审核中，4审核通过，-1审核不通过 |
| `pos_store_id` | `STRING` | 门店pos id |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_name` | `STRING` | 菜品名称 |
| `off_shelf_time` | `STRING` | 生效时间 |
| `off_shelf_date` | `DATETIME` | 生效时间 |
| `submit_time` | `STRING` | 提交时间 |
| `submit_date` | `DATETIME` | 提交时间 |
| `applicant_name` | `STRING` | 申请人 |
| `applicant_job_name` | `STRING` | 申请人职位 |
| `applicant_dept_name` | `STRING` | 申请人部门 |
| `brand_name` | `STRING` | 品牌名称 |
| `off_reason` | `STRING` | 下架原因 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
