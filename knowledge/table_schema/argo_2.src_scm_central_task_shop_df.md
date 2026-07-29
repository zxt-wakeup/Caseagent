# argo_2.src_scm_central_task_shop_df

## 来源任务
- `knowledge/code/src_scm_central_task_shop_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 主键 |
| `task_code` | `STRING` | 盘点任务表code |
| `task_code_group` | `STRING` | 盘点任务表组code |
| `city_code` | `STRING` | 城市code |
| `city_name` | `STRING` | 城市名字 |
| `province_name` | `STRING` | 省份名字 |
| `province_code` | `STRING` | 省份code |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_id` | `STRING` | POS门店ID |
| `sap_shop_code` | `STRING` | sap门店编码 |
| `overall_dept` | `STRING` | 大区 |
| `yc_brand_code` | `STRING` | 逸餐-品牌店code |
| `yc_brand_name` | `STRING` | 逸餐-品牌店名称 |
| `yc_shop_code` | `STRING` | 逸餐-唯一标识 |
| `task_status` | `STRING` | 1:待下发 2:待接取;3:下发失败;4:暂停下发;5:已停止;6:未开始;7:进行中;8:已撤销;9:待复核;10:已完成;11:已超时 |
| `dr` | `STRING` | 删除状态Y代表删除，N代表存在 |
| `fail_reason` | `STRING` | 失败原因 |
| `operation_code` | `STRING` | 操作人code |
| `operation_name` | `STRING` | 操作人名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `submit_time` | `TIMESTAMP` | 提交时间 |
| `notice` | `STRING` | NO未通知，YES已通知 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
