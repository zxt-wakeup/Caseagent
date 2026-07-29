# argo_2.ads_argo_guqing_ratio_df

## 来源任务
- `knowledge/code/ads_argo_all_summary_df.sql`
- `knowledge/code/ads_argo_guqing_ratio_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `no_mid_gq_num` | `DOUBLE` | 非中台门店沽清 |
| `no_mid_sale_num` | `DOUBLE` | 非中台门店售卖 |
| `no_mid_gq_ratio` | `DOUBLE` | 非中台门店沽清率 |
| `mid_gq_num` | `DOUBLE` | 中台门店沽清 |
| `mid_sale_num` | `DOUBLE` | 中台门店售卖 |
| `mid_gq_ratio` | `DOUBLE` | 中台门店沽清率 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
