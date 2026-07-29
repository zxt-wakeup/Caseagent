# udi.ods_chain_scm_collect_df

## 来源任务
- `knowledge/code/dwd_jxc_scm_collect_count_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | 主键 |
| `family_header_code` | `STRING` | 家族长工号 |
| `family_header_name` | `STRING` | 家族长姓名 |
| `family_name` | `STRING` | 家族名称 |
| `overall_dept` | `STRING` | 大区 |
| `city_level` | `STRING` | 城市层级 |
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
| `collect_number` | `STRING` | 领用数量 |
| `collect_reason` | `STRING` | 领用原因 |
| `collect_time` | `STRING` | 领用时间 |
| `attachment_url` | `STRING` | 附件地址 |
| `status` | `STRING` | 数据状态，生效0；未生效1 |
| `batch_id` | `STRING` | 废弃、领用批次id |
| `cost_code` | `STRING` | 成本中心code |
| `cost_name` | `STRING` | 成本中心name |
| `general_ledger_code` | `STRING` | 总账科目code |
| `general_ledger_name` | `STRING` | 总账科目名称 |
| `dr` | `STRING` | Y删除；N未删除 |
| `creator` | `STRING` | 创建人 |
| `modifier` | `STRING` | 修改人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 修改时间 |
| `etl_flag` | `STRING` |  |
| `etl_date` | `STRING` |  |
| `etl_time` | `DATETIME` |  |
| `sap_batch_id` | `STRING` | 过账id |
| `description` | `STRING` | 领用描述 |
| `creator_code` | `STRING` | 领用人code |
| `charge_against_status` | `STRING` | 领用状态:0:未冲销（已领用），1:已冲销(已作废) |
| `collect_status` | `STRING` | 冲销状态:0：已过账，1:未过账   2:计入成本 |
| `prctr_code` | `STRING` | 利润中心编码 |
| `prctr_text` | `STRING` | 利润中心 |
| `change_record_black_list_type` | `STRING` | 库存流水黑名单:1:是,0否 |
| `price_display_flag` | `STRING` | 是否实时显示:1:是,0否 |
| `unit_price` | `STRING` | 单价 |
| `total_price` | `STRING` | 总金额 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
