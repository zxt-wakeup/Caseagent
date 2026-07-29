# argo_2.dwd_algo_strategy_final_date_df

## 来源任务
- `knowledge/code/dwd_algo_strategy_final_date_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | pos门店id |
| `material_code` | `STRING` | 物料编码 |
| `work_time` | `DOUBLE` | 日期 |
| `day_nums` | `STRING` | 天数 |
| `is_deal_busi_day` | `STRING` | 是否处理业务日 |
| `leading_time` | `DOUBLE` | 到货周期（D+0） |
| `business_type` | `STRING` | 业务类型：ZS/FZS |
| `final_date` | `STRING` | 实际可用日 |
| `zs_flag` | `STRING` | 是否直送 |
| `cutoff_flag` | `INT` | 早截单标签，1:早截单 |
| `parent_category_name` | `STRING` | 一级类目名称 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
