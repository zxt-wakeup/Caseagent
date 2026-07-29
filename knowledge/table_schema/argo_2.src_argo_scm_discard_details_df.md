# argo_2.src_argo_scm_discard_details_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_collect_discard_details_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/src_argo_scm_discard_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `family_header_code` | `STRING` | 家族长工号 |
| `family_header_name` | `STRING` | 家族长名称 |
| `family_name` | `STRING` | 家族名称 |
| `overall_dept` | `STRING` | 大区 |
| `city_level` | `BIGINT` | 城市层级 |
| `city_level_name` | `STRING` | 城市层级名称 |
| `province_name` | `STRING` | 省名称 |
| `province_code` | `STRING` | 省编码 |
| `city_name` | `STRING` | 市名称 |
| `city_code` | `STRING` | 市编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_code` | `STRING` | 门店编码 |
| `shop_id` | `STRING` | POS门店ID |
| `sap_code` | `STRING` | sap编码 |
| `depots_name` | `STRING` | 分库名称 |
| `depots_code` | `STRING` | 分库编码 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `mapping_goods_py_full` | `STRING` | 映射物料名称全拼 |
| `mapping_goods_py_short` | `STRING` | 映射物料名称简拼 |
| `material_unit_name` | `STRING` | 物料单位名称 |
| `material_unit_code` | `STRING` | 物料单位编码 |
| `goods_name` | `STRING` | 货物类型名称 |
| `goods_code` | `STRING` | 货物类型编码 |
| `discard_type_name` | `STRING` | 废弃类型名称 |
| `discard_type_code` | `STRING` | 废弃类型编码 0小料台废弃任务、1废弃任务（手动）、2废弃任务  |
| `discard_number` | `DECIMAL(38,18)` | 废弃数量 |
| `discard_unit_name` | `STRING` | 废弃单位名称 |
| `discard_unit_code` | `STRING` | 废弃单位编码 |
| `discard_reason` | `STRING` | 废弃原因 |
| `cost` | `DECIMAL(38,18)` | 成本折算 |
| `discard_time` | `TIMESTAMP` | 废弃时间 |
| `attachment_url` | `STRING` | 附件地址 |
| `discard_status` | `STRING` | 废弃状态 1已完成 2已失效 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `batch_id` | `STRING` | 批次id |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `calculation_process` | `STRING` | 计算过程 |
| `calculation_process_script` | `STRING` | 计算过程-转换过程 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
