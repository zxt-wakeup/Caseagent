# argo_2.ads_beef_order_plan_di

## 来源任务
- `knowledge/code/ads_beef_order_plan_di.sql`
- `knowledge/code/de_feishu_push_beef_order_plan_hf.py`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `pos_store_id` | `STRING` | POS门店编码（主键口径） |
| `biz_date` | `STRING` | 订货日期 |
| `scheme_code` | `STRING` | 策略编码 |
| `scheme_name` | `STRING` | 策略名称 |
| `peak_day_type` | `STRING` | 高低峰日类型 |
| `forecast_raw_total_kg` | `DOUBLE` | 菜品预测未做沽清修正映射后的原始总需求公斤数 |
| `part_raw_unconstrained_kg` | `STRING` | 原始预测口径下，各部位未受总量cap约束的全天需求分布 |
| `part_raw_constrained_kg` | `STRING` | 原始预测口径下，各部位受总量cap约束的全天需求分布 |
| `part_corr_constrained_kg` | `STRING` | 按原始部位结构，在total_corr_cap_kg约束下的全天分布 |
| `part_corr_constrained_kg_1` | `STRING` | 按原始部位结构，在修正后总量cap约束下得到的第一次配送分布 |
| `part_corr_constrained_kg_2` | `STRING` | 按原始部位结构，在修正后总量cap约束下得到的第二次配送分布 |
| `sellout_risk_score` | `DOUBLE` | 沽清风险系数[0,1] |
| `sellout_factor` | `DOUBLE` | 沽清修正倍数 |
| `main_total_kg` | `DOUBLE` | 最终约束后主三部位总公斤数 |
| `other_total_kg` | `DOUBLE` | 最终约束后其他部位总公斤数 |
| `total_constrained_kg` | `DOUBLE` | 最终约束后全部部位总公斤数 |
| `delivery_ratio_1` | `DOUBLE` | 第一次配送比例 |
| `delivery_ratio_2` | `DOUBLE` | 第二次配送比例 |
| `tender_delta_kg` | `DOUBLE` | 嫩肉相对原始需求偏移量kg |
| `fat_delta_kg` | `DOUBLE` | 肥胼相对原始需求偏移量kg |
| `dragon_delta_kg` | `DOUBLE` | 吊龙相对原始需求偏移量kg |
| `total_cap_kg` | `DOUBLE` | 鲜牛肉预测总量kg |
| `total_corr_cap_kg` | `DOUBLE` | 沽清修正后鲜牛肉预测总量kg |
| `qty_1_kg` | `DOUBLE` | 按total_corr_cap_kg第一次配送总公斤数 |
| `qty_2_kg` | `DOUBLE` | 按total_corr_cap_kg第二次配送总公斤数 |
| `scheme_cap_gap_kg` | `DOUBLE` | 方案容量剩余kg |
| `is_main_capped` | `BIGINT` | 主部位是否触发容量压缩 |
| `is_other_capped` | `BIGINT` | 其他部位是否触发容量压缩 |
| `material_base_unit_code` | `STRING` | 物料基本单位 |
| `etl_time` | `DATETIME` | 数据时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
