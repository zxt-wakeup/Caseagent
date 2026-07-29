# alg_prd.dwd_forecast_dish_psd_di

## 来源任务
- `knowledge/code/ads_forecast_data_fusion_std_fix_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `stock_unit` | `STRING` | 库存名称 |
| `biz_date` | `STRING` | 业务日期 |
| `sale_avg` | `FLOAT` | 均值 |
| `sale_standard` | `FLOAT` | 标准差 |
| `calc_date` | `STRING` | 计算日 |
| `etl_time` | `STRING` | 数据插入时间 |
| `if_fg_dish` | `STRING` | 是否成品菜 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
