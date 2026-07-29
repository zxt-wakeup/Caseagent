# argo_2.ads_argo_inventory_accuracy_v2_df

## 来源任务
- `knowledge/code/de_qbi_ads_argo_inventory_accuracy_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `low_zql_cnt` | `INT` | 盘点低准确率物料数 |
| `zql_material_cnt` | `INT` | 盘点总物料数 |
| `zql_zb` | `DOUBLE` | 盘点准确率 |
| `zql_kc_score` | `DOUBLE` | 盘点准确率扣除分数 |
| `collect_excep_num` | `INT` | 领用异常物料数 |
| `discard_excep_num` | `INT` | 废弃异常物料数 |
| `collect_discard_excep_kc_score` | `DOUBLE` | 领用废弃异常扣除分数 |
| `all_kc_score` | `DOUBLE` | 总扣除分数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
