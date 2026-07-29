# argo_2.ads_argo_collect_discard_details_df

## 来源任务
- `knowledge/code/ads_argo_collect_discard_details_df.sql`
- `knowledge/code/de_qbi_ads_argo_collect_discard_details_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `create_time` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `busi_type` | `STRING` | 业务类型 |
| `material_name` | `STRING` | 物料名称 |
| `material_code` | `STRING` | 物料编码 |
| `deal_num` | `STRING` | 领用/废弃数量 |
| `material_unit` | `STRING` | 物料单位 |
| `deal_time` | `STRING` | 领用/废弃时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
