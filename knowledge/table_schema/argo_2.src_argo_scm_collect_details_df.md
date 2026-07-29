# argo_2.src_argo_scm_collect_details_df

## 来源任务
- `knowledge/code/ads_argo_Inventory_accuracy_df.sql`
- `knowledge/code/ads_argo_collect_discard_details_df.sql`
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/ads_argo_mid_store_task_abnormal_details_df.sql`
- `knowledge/code/dwd_argo_purple_card_indicator_df.sql`
- `knowledge/code/src_argo_scm_collect_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `family_header_code` | `STRING` | 家族长工号 |
| `family_header_name` | `STRING` | 家族长姓名 |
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
| `collect_type_name` | `STRING` | 领用类型名称 |
| `collect_type_code` | `STRING` | 领用类型编码 1员工领用 2其他 |
| `collect_number` | `DECIMAL(38,18)` | 领用数量 |
| `collect_reason` | `STRING` | 领用原因 |
| `collect_time` | `TIMESTAMP` | 领用时间 |
| `attachment_url` | `STRING` | 附件地址 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `batch_id` | `STRING` | 废弃、领用批次id |
| `sap_batch_id` | `STRING` | 过账id |
| `cost_code` | `STRING` | 成本中心code |
| `cost_name` | `STRING` | 成本中心name |
| `general_ledger_code` | `STRING` | 总账科目code |
| `general_ledger_name` | `STRING` | 总账科目名称 |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 修改时间 |
| `description` | `STRING` | 领用描述 |
| `creator_code` | `STRING` | 领用人code |
| `charge_against_status` | `STRING` | 冲销状态:0,未冲销（已领用），1:已冲销         |
| `collect_status` | `STRING` | 冲销状态:0,已过账，1:未过账   2:计入成本 |
| `prctr_code` | `STRING` | 利润中心编码 |
| `prctr_text` | `STRING` | 利润中心 |
| `change_record_black_list_type` | `BIGINT` | 库存流水黑名单:1:是,0否 |
| `price_display_flag` | `BIGINT` | 是否实时显示:1:是,0否 |
| `unit_price` | `DECIMAL(38,18)` | 单价 |
| `total_price` | `DECIMAL(38,18)` | 总金额 |
| `sap_voucher_code` | `STRING` | sap凭证编号 |
| `sap_voucher_code_select` | `STRING` | sap凭证编号(查询用) |
| `sap_voucher_time` | `TIMESTAMP` | sap成功同步时间 |
| `collect_summary_id` | `BIGINT` | 领用汇总表id |
| `collect_process_status` | `STRING` | 领用处理状态 |
| `sap_fail_reason` | `STRING` | 过账失败原因 |
| `transfer_time` | `TIMESTAMP` | 门店过账日期 |
| `submit_unit_name` | `STRING` | 提交的单位名称 |
| `submit_material_unit_code` | `STRING` | 提交的单位code |
| `submit_collect_number` | `DECIMAL(38,18)` | 提交的数量 |
| `receive_order_code` | `STRING` | 接收单号 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
