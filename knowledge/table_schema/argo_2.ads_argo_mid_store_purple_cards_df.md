# argo_2.ads_argo_mid_store_purple_cards_df

## 来源任务
- `knowledge/code/ads_argo_mid_store_purple_cards_df.sql`
- `knowledge/code/de_qbi_ads_argo_mid_store_purple_cards_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `busi_date` | `STRING` | 业务日期 |
| `store_name` | `STRING` | 门店名称 |
| `manager_name` | `STRING` | 门店经理 |
| `manager_region_name` | `STRING` | 大区经理 |
| `area_city_name` | `STRING` | 城市名称 |
| `take_score` | `DOUBLE` | 任务执行率得分 |
| `true_score` | `DOUBLE` | 盘点准确率得分 |
| `total_score` | `DOUBLE` | 门店总分 |
| `light_flag` | `STRING` | 红黄绿灯标识 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
