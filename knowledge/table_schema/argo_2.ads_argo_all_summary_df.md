# argo_2.ads_argo_all_summary_df

## 来源任务
- `knowledge/code/ads_argo_all_summary_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `no_mid_gq_num` | `DOUBLE` | 非中台门店沽清数 |
| `no_mid_sale_num` | `DOUBLE` | 非中台门店售卖数 |
| `no_mid_gq_ratio` | `DOUBLE` | 非中台门店沽清率 |
| `mid_gq_num` | `DOUBLE` | 中台门店沽清数 |
| `mid_sale_num` | `DOUBLE` | 中台门店售卖数 |
| `mid_gq_ratio` | `DOUBLE` | 中台门店沽清率 |
| `no_mid_turn_days` | `DOUBLE` | 非中台门店周转天数 |
| `mid_turn_days` | `DOUBLE` | 中台门店周转天数 |
| `mid_return_ratio` | `DOUBLE` | 中台门店退货率 |
| `no_mid_return_ratio` | `DOUBLE` | 非中台门店退货率 |
| `mid_accept_ratio` | `DOUBLE` | 中台门店采纳率 |
| `no_mid_accept_ratio` | `DOUBLE` | 非中台门店采纳率 |
| `money` | `DOUBLE` | 总金额 |
| `total_store_cnt` | `DOUBLE` | 门店数 |
| `total_days` | `DOUBLE` | 总店天 |
| `avg_money` | `DOUBLE` | 店天均过期金额 |
| `mid_cover_ratio` | `DOUBLE` | 中台智能开货物料覆盖率 |
| `all_money` | `DOUBLE` | 历史开货总金额 |
| `mid_cover_money` | `DOUBLE` | 智能开货物料金额 |
| `mid_cover_money_ratio` | `DOUBLE` | 智能开货物料金额占比 |
| `intel_but_not_money` | `DOUBLE` | 可智能开货但是非智能开货_总金额 |
| `intel_but_not_money_ratio` | `DOUBLE` | 可智能开货但是非智能开货_总金额占全部总金额的比例 |
| `intel_but_not_num_ratio` | `DOUBLE` | 可智能开货但暂未智能开货数量占比 |
| `beef_money` | `DOUBLE` | 鲜牛肉金额 |
| `not_intel_open_stat` | `STRING` | 曾经可智能现在已蜀海不可开货占比 |
| `no_mid_material_group_num` | `DOUBLE` | 非中台智能开货物料集数 |
| `no_mid_material_group_num_cover` | `DOUBLE` | 非中台全部开货替换物料集 |
| `no_mid_cover_ratio` | `DOUBLE` | 非中台智能开货物料覆盖率 |
| `mid_all_open_count` | `DOUBLE` | 中台门店总开货记录数 |
| `mid_intel_count` | `DOUBLE` | 中台门店智能开货记录数 |
| `mid_no_intel_count` | `DOUBLE` | 中台门店非智能开货记录数 |
| `mid_intel_count_ratio` | `DOUBLE` | 中台门店智能开货记录占比 |
| `mid_no_intel_count_ratio` | `DOUBLE` | 中台门店非智能开货记录占比 |
| `mid_store_accept_ratio` | `DOUBLE` | 中台门店智能开货采购率 |
| `mid_intel_ratio` | `DOUBLE` | 中台门店自动化率 |
| `mid_alldata_unintal` | `DOUBLE` | 中台门店整体未智能开货 |
| `no_mid_all_open_count` | `DOUBLE` | 非中台门店总开货记录数 |
| `no_mid_intel_count` | `DOUBLE` | 非中台门店智能开货记录数 |
| `no_mid_no_intel_count` | `DOUBLE` | 非中台门店非智能开货记录数 |
| `no_mid_intel_count_ratio` | `DOUBLE` | 非中台门店智能开货记录占比 |
| `no_mid_no_intel_count_ratio` | `DOUBLE` | 非中台门店非智能开货记录占比 |
| `no_mid_store_accept_ratio` | `DOUBLE` | 非中台门店智能开货采购率 |
| `no_mid_intel_ratio` | `DOUBLE` | 非中台门店自动化率 |
| `no_mid_alldata_unintal` | `DOUBLE` | 非中台门店整体未智能开货 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
