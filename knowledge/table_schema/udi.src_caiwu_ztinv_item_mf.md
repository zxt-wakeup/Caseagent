# udi.src_caiwu_ztinv_item_mf

## 来源任务
- `knowledge/code/dwd_sap_inventory_deal_mi.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mandt` | `STRING` | 集团 |
| `id` | `STRING` | 库存录入ID |
| `line` | `INT` | 行号 |
| `status` | `STRING` | 状态 |
| `bmid` | `STRING` | 部门编号 |
| `bukrs` | `STRING` | 公司代码 |
| `werks` | `STRING` | 工厂 |
| `matnr` | `STRING` | 物料编号 |
| `matxt` | `STRING` | 物料描述 |
| `meins` | `STRING` | 基本单位 |
| `menge` | `DECIMAL(13,3)` | 库存数量 |
| `menge_pd` | `DECIMAL(13,3)` | 盘点数量 |
| `msehi1` | `STRING` | 盘点单位 |
| `pici` | `STRING` | 批次 |
| `users` | `STRING` | 创建人 |
| `zdate` | `STRING` | 日期 |
| `ztime` | `STRING` | 时间 |
| `pdate` | `STRING` | 凭证中的过帐日期 |
| `mat_doc` | `STRING` | 物料凭证编号 |
| `zxtly` | `STRING` | 数据来源 |
| `ms` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ms` | `STRING` |  |
