# argo_2.scm_stock_task_shop_new

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_incomplete_inventory_details_df.sql`
- `knowledge/code/ads_argo_inventory_detail_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/dwd_jxc_store_data_base_df.sql`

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
| `sap_shop_code` | `STRING` | scp门店编码 |
| `task_status` | `STRING` | 1:待下发 2:待接取;3:下发失败;4:暂停下发;5:已停止;6:未开始;7:进行中;8:已撤销;9:待复核;10:已完成;11:已超时 |
| `dr` | `STRING` | 删除状态Y代表删除，N代表存在 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `operation_code` | `STRING` | pos方操作人 |
| `operation_name` | `STRING` | pos方操作人名 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `own_category_id` | `STRING` | 自建分类id |
| `own_category_name` | `STRING` | 自建分类名称 |
| `kpad_stop_flag` | `STRING` | 是否为门店手动结束 Y 是 |
| `fail_reason` | `STRING` | 失败原因 |
| `overall_dept` | `STRING` | 大区 |
| `second_own_category_id_str` | `STRING` | 二级类目id |
| `second_own_category_name_str` | `STRING` | 二级类目名称 |
| `pt` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `pt` | `STRING` |  |
